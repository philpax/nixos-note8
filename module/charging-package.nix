{
  lib,
  runCommand,
  makeWrapper,
  patch,
  runtimeShell,
  coreutils,
  gawk,
  i2c-tools,
  util-linux,
  postmarketos-note8,
}:
runCommand "greatlte-charging"
  {
    nativeBuildInputs = [
      makeWrapper
      patch
    ];
    path = lib.makeBinPath [
      coreutils
      gawk
      i2c-tools
      util-linux
    ];
  }
  ''
    addons=${postmarketos-note8}/rootfs-addons
    install -Dm755 $addons/usr-libexec/greatlte-charging $out/bin/greatlte-charging
    install -Dm755 $addons/usr-local-bin/charger $out/bin/charger
    install -Dm755 ${./charging-reset.sh} $out/bin/greatlte-charging-reset
    # The script started about twelve processes each second, also with the screen off.
    patch -d $out/bin -p1 < ${./charging-poll-less.patch}
    for script in $out/bin/*; do
      substituteInPlace $script --replace-fail '#!/bin/sh' '#!${runtimeShell}'
      wrapProgram $script --prefix PATH : $path
    done
  ''
