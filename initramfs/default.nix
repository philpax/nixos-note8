{
  runCommand,
  cpio,
  # Static aarch64 packages.
  busybox,
  runCommandCC,
}:
let
  reboot-download = runCommandCC "reboot-download" { } ''
    $CC -static -Wall -Werror -O2 -o $out ${./reboot-download.c}
  '';
in
runCommand "initrd-greatlte" { nativeBuildInputs = [ cpio ]; } ''
  mkdir -p root/{bin,dev,proc,sys,run,mnt,etc,tmp} $out
  install -m755 ${busybox}/bin/busybox root/bin/busybox
  install -m755 ${reboot-download} root/bin/reboot-download
  ln -s busybox root/bin/sh
  install -m755 ${./init} root/init
  find root -exec touch -h -d @1 {} +
  (cd root && find . | sort | cpio -o -H newc -R 0:0 --reproducible --quiet) | gzip -9n > $out/initrd
''
