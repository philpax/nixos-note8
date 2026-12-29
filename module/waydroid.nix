# What Waydroid needs on this phone. It does nothing unless virtualisation.waydroid is enabled.
{ waydroidMesa }:
{
  config,
  lib,
  pkgs,
  ...
}:
{
  # Linux 7.4 only has the Rust driver for binder, which contains binderfs. The Waydroid module still asks for the
  # options of the C driver.
  options.system.requiredKernelConfig = lib.mkOption {
    apply = lib.filter (
      option:
      !lib.elem option.configLine [
        "CONFIG_ANDROID_BINDER_IPC=y"
        "CONFIG_ANDROID_BINDERFS=y"
      ]
    );
  };

  config = lib.mkIf config.virtualisation.waydroid.enable {
    # For build.sh and the like: this is built on x86_64.
    system.build.waydroidMesa = waydroidMesa;

    # The driver has to be the same version as the libraries around it, so an image with another Mesa keeps its own.
    systemd.services.waydroid-container.preStart = ''
      driver=lib64/libgallium_dri.so
      image=/var/lib/waydroid/images/vendor.img
      overlay=/var/lib/waydroid/overlay/vendor
      if [ -e $image ] && ${pkgs.e2fsprogs}/bin/debugfs -R "cat /$driver" $image 2>/dev/null \
        | ${pkgs.gnugrep}/bin/grep -aqF "Mesa ${waydroidMesa.version} "; then
        ${pkgs.coreutils}/bin/install -Dm644 ${waydroidMesa}/$driver $overlay/$driver
      else
        ${pkgs.coreutils}/bin/rm -f $overlay/$driver
      fi
    '';
  };
}
