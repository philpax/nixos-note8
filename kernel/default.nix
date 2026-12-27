{
  linuxManualConfig,
  linux_7_4,
}:
linuxManualConfig {
  pname = "linux-greatlte";
  inherit (linux_7_4) version src;
  modDirVersion = "7.4.0";
  configfile = ./config;
  kernelPatches = map (name: {
    inherit name;
    patch = ./patches + "/${name}";
  }) (builtins.attrNames (builtins.readDir ./patches));
  extraMeta.platforms = [ "aarch64-linux" ];
}
