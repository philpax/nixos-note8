{
  lib,
  runCommand,
  dtc,
  python3,
  initramfs,
  uniloader,
}:
{
  kernel,
  kernelParams,
}:
let
  # S-Boot passes no usable command line. The kernel takes it from the device tree.
  dtb = runCommand "greatlte.dtb" { nativeBuildInputs = [ dtc ]; } ''
    install -m644 ${kernel}/dtbs/exynos/exynos8895-greatlte.dtb $out
    fdtput -t s $out /chosen bootargs ${lib.escapeShellArg (toString kernelParams)}
    # The gadget cannot wake the host from USB 2.0 LPM, so replies wait for the next host packet.
    fdtput $out /soc@0/usb@10c00000/usb@0 snps,usb2-gadget-lpm-disable
  '';

  loader = uniloader {
    image = "${kernel}/Image";
    inherit dtb;
    ramdisk = "${initramfs}/initrd";
  };
in
runCommand "boot-greatlte.img"
  {
    nativeBuildInputs = [ python3 ];
    passthru = { inherit dtb loader; };
  }
  ''
    python3 ${./mkboot.py} ${loader} $out
  ''
