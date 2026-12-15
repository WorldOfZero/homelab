# RomM streaming

[romm-webstation](https://github.com/romm-streaming/romm-broker) runs the emulators that a browser cannot, for example for GameCube, Wii, PS2 and Xbox. A game runs on the GPU of minerva, and RomM shows the video in the browser. Only one game runs at a time.

The container has no tailnet node. The sidecar of `services/romm` serves it at `https://romm.comet-stork.ts.net/streaming/`, because the stream must have the same address as RomM.

## Before you start

The container needs NVIDIA driver 580 or newer, and works best with 595.80 or newer. On minerva, check the driver and the device that shows the picture:

```bash
nvidia-smi --query-gpu=driver_version,memory.used --format=csv
sudo nvidia-modprobe --modeset
ls -l /dev/nvidia-modeset
```

- With a driver older than 580, do not deploy this stack. The driver comes with TrueNAS, so it changes only with a TrueNAS update.
- Drivers 580 to 594 also need kernel parameters and a dummy HDMI plug. See the [GPU guide](https://romm-streaming.github.io/romm-broker/docs/container).
- The T400 has 4 GB of memory, which Jellyfin and Ollama also use. A game can slow down a transcode.

## First deploy

1. In the TrueNAS UI, create `/mnt/Fast/Configuration/romm-streaming`. Owner `1000:1000`.
2. Make a secret with `openssl rand -hex 32`. Put it in the values file as `ROMM_BROKER_SECRET`, in the `shared` section. Also add it to the variables of the `romm` stack in Portainer. **It gives access to a shell in the container, so keep it secret.**
3. Update the `romm` stack, so that it makes the `romm-streaming` network and gets the secret.
4. Add this section to `/mnt/Fast/Configuration/romm/data/config/config.yml`. The file can have other sections, and RomM keeps this one when you change settings in its UI.

   ```yaml
   streaming:
     enabled: true
     containers:
       - protocol: webstation
         host: /streaming
         subfolder: /streaming
         broker_host: http://webstation:3000
         label: Emulator
         platforms:
           ngc: dolphin
           wii: dolphin
           ps2: pcsx2
           xbox: xemu
   ```

5. Restart `app-romm`.
6. Create this stack: `nu scripts/portainer-sync.nu create romm-streaming`.
7. Log in to RomM as an admin and open the desktop of the container. Open each emulator once, and set it up:
   - Dolphin needs no files.
   - PCSX2 needs a PS2 BIOS.
   - xemu needs the MCPX boot ROM, the flash ROM and a hard disk image. Start it again after you select them. It plays only `.iso` files in the XISO format.

Start with one GameCube game.

## Security

A person who plays a game can also open a terminal in the container, from the right-click menu. Thus the container has only the `romm-streaming` network. It has no internet access, and the only other container on that network is the sidecar of RomM. The games are read-only. Because there is no internet access, an emulator cannot download updates or patches.

## More consoles

Add a line to `platforms` in `config.yml`, for example `wiiu: cemu` or `dc: flycast`. The [emulator list](https://romm-streaming.github.io/romm-broker/docs/emulators) has the names. Xbox 360, PS3 and PS4 need a faster GPU than the T400.

## Stop the streams

Set `enabled: false` in the `streaming` section and restart `app-romm`. Then stop this stack. RomM continues to work without it.
