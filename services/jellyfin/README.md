# Jellyfin

Jellyfin runs as `app-jellyfin` behind the `tailscale-jellyfin` sidecar. It is reachable at
`https://jellyfin.comet-stork.ts.net`. Config and cache are on the Fast pool
(`/mnt/Fast/Configuration/jellyfin/`), and media is on Vault (`/mnt/Vault/Media`).

Some settings live only in Jellyfin's own config files under `/config/config/`, not in this repo.
This file records the values those settings must have, so the server can be rebuilt.

## Storage

- **Media is read-only.** The compose file mounts `/mnt/Vault/Media` at `/media` with
  `read_only: true`. Writes to Vault wake the HDDs, and each write touches a wide RAIDZ2 vdev.
  Jellyfin keeps its metadata under `/config` on the Fast pool (see
  [[keep-jellyfin-writes-off-vault]]).
- **Transcodes are in RAM.** A 4 GB tmpfs is mounted at `/cache/transcodes`, which is the
  default transcode path of the Jellyfin image. Do not set a different "Transcode path" in
  Dashboard → Playback → Transcoding, or the tmpfs is not used (see
  [[verify-jellyfin-transcode-tmpfs]]).

Because the media is read-only, these settings must be off for each library, in
**Dashboard → Libraries → (library) → Manage library**. They are stored in the
`options.xml` file of each library, under
`/mnt/Fast/Configuration/jellyfin/config/root/default/<library>/`.

| Setting (UI) | `options.xml` key | Value | Why |
|---|---|---|---|
| Save artwork into media folders | `SaveLocalMetadata` | off | Jellyfin cannot write next to read-only media |
| Metadata savers (Nfo) | `MetadataSavers` | empty | NFO files are written next to the media |
| Save subtitles with media | `SaveSubtitlesWithMedia` | off | Downloaded subtitles are written next to the media. On by default |
| Save lyrics with media | `SaveLyricsWithMedia` | off | Downloaded lyrics are written next to the media |
| Save trickplay images next to media | `SaveTrickplayWithMedia` | off | Trickplay images are written next to the media |

Check all libraries on minerva:

```bash
sudo find /mnt/Fast/Configuration/jellyfin/config/root/default -name options.xml \
  -exec grep -H -E 'SaveLocalMetadata|<MetadataSavers|SaveSubtitlesWithMedia|SaveLyricsWithMedia|SaveTrickplayWithMedia' {} +
```

## API clients

Jellyfin 12 removed the `/emby` and `/mediabrowser` routes and turned off legacy
authentication: the `X-Emby-Token` and `X-MediaBrowser-Token` headers and the `api_key` query
parameter. A client must send the `Authorization: MediaBrowser Token="…"` header, or the
`ApiKey` query parameter. These clients call the API of this server:

| Client | Where it is configured | Jellyfin 12 |
|---|---|---|
| Seerr | Seerr settings (its own database) | Not confirmed. Test the login after the upgrade |
| Sonarr and Radarr library refresh | Settings → Connect in each app (if configured) | Not confirmed. Test a connection |
| Moonfin clients | Moonbase plugin | Moonbase 2.x supports Jellyfin 12 |

If a client that you need fails with 401 or 403 after the upgrade, you can turn legacy
authentication on again for a short time: set `EnableLegacyAuthorization` to `true` in
`/mnt/Fast/Configuration/jellyfin/config/config/system.xml`, and restart the container.
Jellyfin plans to remove legacy authentication, so update the client instead.

## Hardware transcoding (NVIDIA RTX 2000 Ada)

minerva has an **NVIDIA RTX 2000 Ada 16GB** (Ada Lovelace, AD107). It replaced the T400 4GB on
2026-12-24. The compose file passes it to the container (the `deploy.resources.reservations.devices`
block and the `NVIDIA_*` variables). Check it with `sudo docker exec app-jellyfin nvidia-smi`.
Jellyfin shares it with Immich machine learning, Ollama and Sunshine.

Set these values in **Dashboard → Playback → Transcoding**. They are stored in
`/mnt/Fast/Configuration/jellyfin/config/config/encoding.xml`.

| Setting (UI) | `encoding.xml` key | Value | Why |
|---|---|---|---|
| Hardware acceleration | `HardwareAccelerationType` | **NVIDIA NVENC** (`nvenc`) | Before [[enable-jellyfin-nvenc-transcoding]] this was `none`, so every transcode ran on the CPU |
| Enable hardware decoding for | `HardwareDecodingCodecs` | H264, HEVC, MPEG2, MPEG4, VC1, VP8, VP9, **AV1** | What Ada's NVDEC decodes. AV1 is new: the T400 could not decode it |
| HEVC 10bit / VP9 10bit | `EnableDecodingColorDepth10Hevc` / `…Vp9` | on | Ada decodes 10-bit HEVC and VP9 (HDR remuxes) |
| HEVC RExt 8/10bit, HEVC RExt 12bit | `EnableDecodingColorDepth10HevcRext` / `…12HevcRext` | off | 4:2:2 and 4:4:4 content is rare, and NVDEC can't decode 4:2:2 |
| Enable enhanced NVDEC decoder | `EnableEnhancedNvdecDecoder` | on | Jellyfin's default for NVIDIA |
| Enable hardware encoding | `EnableHardwareEncoding` | on | Encode with NVENC |
| Allow encoding in HEVC format | `AllowHevcEncoding` | on | Smaller streams at the same quality for clients that play HEVC. Jellyfin falls back to H.264 for the others |
| Allow encoding in AV1 format | `AllowAv1Encoding` | **on** | Ada has an AV1 encoder (`av1_nvenc`). AV1 needs about 30-40% less bandwidth than H.264 at the same quality, which helps remote streams. Jellyfin uses it only for clients that play AV1 |
| Enable tone mapping | `EnableTonemapping` | on | CUDA tone mapping turns HDR into SDR on the GPU, for clients without HDR |
| Throttle transcodes | `EnableThrottling` | on | Stops encoding once the client has enough buffer. Saves GPU and tmpfs space |
| Delete segments | `EnableSegmentDeletion` | on | Deletes segments the client has already played, so long transcodes fit in the 4 GB tmpfs (see [[verify-jellyfin-transcode-tmpfs]]) |

Leave the other values at their defaults. The RTX 2000 Ada is a professional card, so the
GeForce limit on concurrent NVENC sessions doesn't apply. Its 16 GB of memory holds many 4K
tone-mapped streams at once; the 4 GB tmpfs for segments is the tighter limit.

### Check that it works

1. In a web browser client, play an HEVC or 4K film. In the player settings, set the quality to
   **720p - 4 Mbps** to force a transcode.
2. On minerva, while it plays:

   ```bash
   # GPU memory and encoder/decoder use should rise. Inside the container nvidia-smi
   # can't see processes, so an empty process list is normal.
   sudo docker exec app-jellyfin nvidia-smi --query-gpu=memory.used,utilization.encoder,utilization.decoder --format=csv
   # The newest transcode log should show CUDA decode and NVENC encode
   sudo sh -c 'f=$(ls -t /mnt/Fast/Configuration/jellyfin/config/log/FFmpeg.Transcode-*.log | head -1); grep -o -E -- "-hwaccel cuda|-init_hw_device cuda[^ ]*|h264_nvenc|hevc_nvenc|av1_nvenc|tonemap_cuda" "$f" | sort -u'
   ```

   Expect `-hwaccel cuda` (or `-init_hw_device cuda…`), an NVENC encoder (`h264_nvenc`, `hevc_nvenc`, or `av1_nvenc` for a client that plays AV1), and `tonemap_cuda` for an HDR film.
   Verified on 2026-10-11, on the T400, with an HDR film: about 780 MiB of GPU memory, 93% encoder and 48% decoder use.
   Encoder use is high at the start, because Jellyfin encodes ahead as fast as it can until throttling starts.
3. In Dashboard → Activity (or the playback info overlay), the stream should show "Transcoding"
   with a hardware-accelerated video codec.

## Taildash search

The service `taildash-search` lets the Taildash search box find films, series and music in Jellyfin, with the account of each viewer. It is its own tailnet node, `jellyfin-search`, with `tag:provides-search` and `tag:media`.

First deploy:

1. The tailnet policy in homelab-private must have `tag:provides-search`.
2. Turn on Quick Connect: Dashboard → General → Quick Connect.
3. Make the state folder, owned by the image user: `sudo install -d -o 65532 -g 65532 -m 700 /mnt/Fast/Configuration/jellyfin/taildash-search`.
4. Make an auth key with the tags `tag:provides-search` and `tag:media`. Set it as `TAILDASH_SEARCH_AUTHKEY` in the Portainer stack variables. Remove the auth key after the first start.

Each viewer connects their own Jellyfin account the first time they search: the results show "Connect your Jellyfin account", and Jellyfin asks for a Quick Connect code. The state folder holds the Jellyfin token of each viewer.
