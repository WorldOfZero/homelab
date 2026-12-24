# Wolf

[Wolf](https://github.com/games-on-whales/wolf) streams games from minerva to
[Moonlight](https://moonlight-stream.org) clients on the tailnet: a phone, a laptop, a TV or a
handheld. The game runs on minerva, on the RTX 2000 Ada, and Moonlight shows it on the device. It
replaces Sunshine.

- Each Moonlight client gets its own virtual display and its own app container, so several people
  can play at once. Wolf starts the app containers through the Docker socket when a client opens an
  app, and stops them when the client leaves.
- The apps that Wolf has at first: EmulationStation (ES-DE), RetroArch, Steam, Lutris, Pegasus,
  Prism Launcher, Kodi, Firefox, and a desktop. Each one is a `ghcr.io/games-on-whales/<app>` image
  that Wolf pulls the first time someone opens it, so the first start takes a few minutes.
- EmulationStation and RetroArch play the ROMs of the RomM library, read-only. RomM stays the
  library: covers, saves in the browser, and downloads.
- Wolf runs on the tailnet node `wolf.comet-stork.ts.net`. Moonlight connects to it on TCP 47984,
  47989 and 48010, and UDP 47999, 48100 and 48200.

## Host steps before the first deploy

Wolf needs more from the host than the other stacks. Run these on minerva first.

1. **The NVIDIA DRM module with modeset.** Wolf makes a virtual display on the GPU.

   ```bash
   sudo cat /sys/module/nvidia_drm/parameters/modeset   # must print Y
   ```

   If it prints `N`, or the file is missing, set the kernel option in TrueNAS. Check first that
   `sudo midclt call system.advanced.config` has the field `kernel_extra_options`; if not, ask
   before you change the boot options another way.

   ```bash
   sudo midclt call system.advanced.update '{"kernel_extra_options": "nvidia-drm.modeset=1"}'
   ```

   Then reboot. Keep the other kernel options if `midclt call system.advanced.config` shows some.
   On minerva this was set on 2026-12-24.
2. **The NVIDIA runtime of Docker.** Wolf starts each app container with the runtime `nvidia`.

   ```bash
   sudo docker info --format '{{json .Runtimes}}'   # must have "nvidia"
   ```

   If it has no `nvidia`, see [When an app does not start](#when-an-app-does-not-start).
3. **uinput and the udev rules.** Wolf makes virtual gamepads with `/dev/uinput` and `/dev/uhid`.

   ```bash
   ls -l /dev/uinput /dev/uhid   # both must exist. On TrueNAS 24.10 they are built into the kernel.
   sudo curl -fsSL https://raw.githubusercontent.com/games-on-whales/wolf/stable/85-wolf.rules \
     -o /etc/udev/rules.d/85-wolf.rules
   sudo udevadm control --reload-rules && sudo udevadm trigger --subsystem-match=misc --subsystem-match=input
   ```

   A TrueNAS update can remove a file in `/etc`. To make the rules last, add a **Post Init**
   script of the type **Command** under **System > Advanced > Init/Shutdown Scripts**:

   ```bash
   curl -fsSL https://raw.githubusercontent.com/games-on-whales/wolf/stable/85-wolf.rules -o /etc/udev/rules.d/85-wolf.rules; udevadm control --reload-rules; udevadm trigger --subsystem-match=misc --subsystem-match=input
   ```
4. **The folder.** In the TrueNAS UI, create `/mnt/Fast/Configuration/wolf`, owner `1000:1000`.
5. **The tailnet policy.** The node `wolf` gets `tag:container` and `tag:game-streams` at its
   first login. The policy in homelab-private lets `group:game-users` and the partners reach
   `tag:game-streams` on TCP 443, 47984, 47989 and 48010, and UDP 47999, 48100 and 48200. Apply
   the policy before the first deploy.

## First deploy

1. Create the stack: `nu scripts/portainer-sync.nu create wolf`.
2. Watch the log: `sudo docker logs -f wolf`. Wolf writes `cfg/config.toml` on the first start.
3. Give the ROMs to EmulationStation and RetroArch: stop the stack, then in
   `/mnt/Fast/Configuration/wolf/cfg/config.toml`, set the `mounts` of the apps with the titles
   `EmulationStation` and `RetroArch`:

   ```toml
   mounts = ["/mnt/Vault/Media/Games:/home/retro/ROMs:ro"]
   ```

   Start the stack again. Wolf writes paired clients to the same file, so the file is not in this
   repo. ES-DE looks for a folder for each system in `ROMs`. Most folder names of RomM (`snes`,
   `n64`, `gba`, ...) are the same as the names of ES-DE. For a system with another name, make a
   symlink in the library.
4. **Pair a client.** In Moonlight, add the host `wolf.comet-stork.ts.net`. Moonlight shows a PIN.
   The log of Wolf shows a link to `http://.../pin/#...`: open it as
   `https://wolf.comet-stork.ts.net/pin/#...`, and type the PIN.
5. In Moonlight, open **Wolf UI**, then a profile, then an app.

## Encoding

Wolf picks the encoder from the GPU: NVENC for H.264, HEVC and AV1. Moonlight asks for AV1 when the
client can decode it (for example a recent phone, a PC with an RTX 40 or Radeon RX 7000, or an
Apple M3), else HEVC, else H.264. Set the codec and the bitrate in the settings of Moonlight. Over the
tailnet, 20-30 Mbps at 1080p is a good start.

## When an app does not start

- **A black screen with a cursor** the first time: Wolf pulls the image of the app. Watch
  `sudo docker logs -f wolf`.
- **`unknown or invalid runtime name: nvidia`** in the log: Docker on minerva gives the GPU with
  device requests, not with the runtime `nvidia`. Give each app a device request in
  `config.toml`; then Wolf does not set the runtime. In the `base_create_json` of the app, add to
  `HostConfig`:

  ```json
  "DeviceRequests": [{"Driver": "nvidia", "Count": -1, "Capabilities": [["gpu"]]}]
  ```

  And add `"NVIDIA_VISIBLE_DEVICES=all", "NVIDIA_DRIVER_CAPABILITIES=all"` to its `env`.
- **No gamepad in the game:** do host step 3 again, and restart the stack.
- **The stream does not start, or stops at once:** Wolf gives Moonlight the address of its RTSP
  server. If it gives an address of the Docker network, set `WOLF_INTERNAL_IP` in the compose file
  to the tailnet IP of `wolf` (`tailscale ip -4` in `tailscale-wolf`).
- **`Unable to get the container that is running Wolf`** or mounts of `/etc/wolf` in the log of an
  app: the paths in the compose file must be the same inside and outside the container. See the
  comment there.
