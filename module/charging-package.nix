{
  lib,
  runCommand,
  makeWrapper,
  runtimeShell,
  coreutils,
  gawk,
  i2c-tools,
  util-linux,
  postmarketos-note8,
}:
runCommand "greatlte-charging"
  {
    nativeBuildInputs = [ makeWrapper ];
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
    for script in $out/bin/*; do
      substituteInPlace $script --replace-fail '#!/bin/sh' '#!${runtimeShell}'
      wrapProgram $script --prefix PATH : $path
    done
  ''
