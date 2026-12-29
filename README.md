# NixOS on the Galaxy Note 8

NixOS hardware support for the Samsung Galaxy Note 8 (SM-N950F, `greatlte`), with Linux 7.4. The system starts from a microSD card and can move to the internal storage. Its boot image replaces the one of Android.

The hardware support comes from [postmarketos-note8-RIL](https://github.com/athulkrishnan97/postmarketos-note8-RIL) by athulkrishnan97. This repository ports its kernel patches from Linux 7.0 to 7.4 and packages the result as a NixOS module.

## Status

| Feature | State |
| --- | --- |
| Boot, SSH over USB and WiFi | Works |
| microSD | Works at UHS SDR50, about 37 MB/s |
| Internal storage | Works, about 330 MB/s. The root filesystem can be on it. |
| Display, touch, and GPU | Work. Phosh and Firefox render on the Mali-G71 at 1440x2960 and 60 Hz. |
| S Pen | Works, with pressure, tilt, the button, and the switch in the slot |
| CPU | Idle cores power down. The voltages follow the speed group that is fused into the chip. |
| Memory | Runs at 1794 MHz, and at 676 MHz while the panel is off. A higher `min_freq` in `/sys/class/devfreq/memory-frequency` keeps it faster. |
| Charging | 500 mA from a USB port works. USB PD at 9 V is not tested. |
| Suspend | Works with `s2idle`, but is off by default. The power key, the Bixby key, and the clock wake the phone. WiFi is off during suspend, so it cannot. The screen stays off after the clock wakes the phone. In the first minute after a start, the phone can take 25 s to suspend, and an alarm in that time does not wake it. The WiFi firmware can crash after a wakeup, and the driver then starts it again. |
| Audio | The loudspeaker works at 48 kHz, without the speaker protection of the stock firmware. The earpiece and the headphones are routed but not tested. The microphones are not routed. |
| Waydroid | Works, with the GPU. The module replaces Android's OpenGL driver with a patched one, for 64-bit apps only. |
| Bluetooth | The driver is present. Not tested. |
| Modem | The patches are not ported |

The module does not select a desktop. With Phosh, `services.desktopManager.phosh.phocConfig.outputs.DSI-1.scale = 3;` gives a usable size.

Mesa reports OpenGL 3.1 on this GPU and offers no storage buffers in vertex shaders, because writes to them are not safe there. A program that only reads one can run with `PAN_MESA_DEBUG=noafbc,vs_ssbo`. Ghostty also needs `MESA_GL_VERSION_OVERRIDE=4.3` and `MESA_GLSL_VERSION_OVERRIDE=430`.

## Usage

`nixosModules.default` contains the hardware support. The template is a minimal configuration that imports it.

```sh
nix flake init -t github:philpax/nixos-note8
```

The module adds two build outputs to the configuration:

- `system.build.rootImage`: the root filesystem for the microSD card.
- `system.build.bootImage`: the kernel, device tree, and initramfs for the `BOOT` partition. It uses `boot.kernelParams` and the device of `fileSystems."/"`.

## Installation

The build needs an x86_64 NixOS machine with `boot.binfmt.emulatedSystems = [ "aarch64-linux" ];`. It compiles Mesa under emulation, because Mesa 26.3 calculates shader derivatives incorrectly on this GPU. This took 23 minutes with 16 threads. The phone needs an unlocked bootloader.

1. Set the SSH key in `configuration.nix`. The first login is over SSH.

2. Build both images.

   ```sh
   nix build .#nixosConfigurations.note8.config.system.build.rootImage -o result-root
   nix build .#nixosConfigurations.note8.config.system.build.bootImage -o result-boot
   ```

3. Create one partition on the microSD card and write the root image to it. This erases the card. Replace `sdX` with the card.

   ```sh
   echo 'start=4MiB, type=linux' | sudo sfdisk --label gpt /dev/sdX
   sudo dd if=result-root of=/dev/sdX1 bs=4M conv=fsync status=progress
   ```

4. Put the card in the phone. Hold Power, Volume Down, and Bixby until the warning screen appears, then press Volume Up. Connect USB and flash the boot image.

   ```sh
   nix run nixpkgs#heimdall -- flash --BOOT result-boot
   ```

5. Connect with `ssh user@172.16.42.1`.

To return to Android, flash the `BOOT` image from the stock firmware.

## Internal storage

The initramfs finds the root filesystem by its label, `NIXOS_NOTE8`. The root filesystem can therefore move from the card to `USERDATA`, the largest partition of the internal storage. This erases the data of Android.

Format `USERDATA` as ext4 with another label, copy the root filesystem to it, and check the copy. Then swap the two labels with `e2label` and restart the phone. The boot image does not change. The card keeps the old system, and swapping the labels again starts it.

## Updates

```sh
nixos-rebuild switch --flake .#note8 --target-host user@172.16.42.1 --sudo
```

A change to the kernel or its parameters also needs a new boot image. This command restarts the phone into download mode, ready for heimdall:

```sh
sudo systemctl reboot --reboot-argument=download
```

## Debugging

If the initramfs does not find the root filesystem, it opens a root shell on USB after 15 seconds. `nc 172.16.42.1 23` connects to it, and `reboot-download` restarts the phone into download mode. The `debug-boot-image` package always stops in this shell.

## Credits

- [postmarketos-note8-RIL](https://github.com/athulkrishnan97/postmarketos-note8-RIL): kernel patches, uniLoader port, charging service, and research. The build also downloads the Samsung and Broadcom firmware from there.
- [uniLoader](https://github.com/ivoszbg/uniLoader): bootloader shim.
- Karp Arabachyan and Erik Faye-Lund: the [Mesa fix](https://gitlab.freedesktop.org/mesa/mesa/-/merge_requests/47519) for the Mali-G71, backported here.
- `claude-opus-5-6`, an AI model, wrote the port to Linux 7.4, the microSD fix, the CPU idle and voltage drivers, the display memory fix, the S Pen support, and the Nix code.

The kernel patches are licensed under GPL-2.0, and the Mesa patches under MIT.
