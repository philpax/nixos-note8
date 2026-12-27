# The root filesystem as an ext4 image. The first boot grows it to its partition.
{ buildPkgs }:
{
  config,
  modulesPath,
  ...
}:
{
  system.build.rootImage = buildPkgs.callPackage "${modulesPath}/../lib/make-ext4-fs.nix" {
    storePaths = [ config.system.build.toplevel ];
    volumeLabel = "NIXOS_NOTE8";
    populateImageCommands = ''
      mkdir -p files/nix/var/nix/profiles files/etc
      ln -s ${config.system.build.toplevel} files/nix/var/nix/profiles/system-1-link
      ln -s system-1-link files/nix/var/nix/profiles/system
      touch files/etc/NIXOS
    '';
  };

  boot.postBootCommands = ''
    if [ -f /nix-path-registration ]; then
      ${config.nix.package.out}/bin/nix-store --load-db < /nix-path-registration
      rm /nix-path-registration
    fi
  '';
}
