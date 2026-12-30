# Hardware support for the Galaxy Note 8.
#
# system.build.rootImage is the root filesystem for the microSD card. system.build.bootImage is the
# boot image for the BOOT partition.
{
  kernel,
  firmware,
  mkBootImage,
  waydroidMesa,
  buildPkgs,
  postmarketos-note8,
}:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib) mkDefault;

  # The initramfs finds the root filesystem with findfs, which does not know /dev/disk.
  rootParam =
    lib.replaceStrings
      [
        "/dev/disk/by-label/"
        "/dev/disk/by-uuid/"
      ]
      [
        "LABEL="
        "UUID="
      ]
      config.fileSystems."/".device;
in
{
  imports = [
    (import ./image.nix { inherit buildPkgs; })
    (import ./audio.nix { inherit postmarketos-note8; })
    (import ./charging.nix {
      greatlte-charging = pkgs.callPackage ./charging-package.nix { inherit postmarketos-note8; };
    })
    (import ./waydroid.nix { inherit waydroidMesa; })
    ./video.nix
  ];

  nixpkgs.hostPlatform = mkDefault "aarch64-linux";

  boot.kernelPackages = pkgs.linuxPackagesFor kernel;
  boot.kernelParams = import ../kernel/params.nix ++ [ "root=${rootParam}" ];
  # ramoops keeps the console output of a crash.
  boot.consoleLogLevel = mkDefault 6;

  # The kernel, device tree and initramfs live in the BOOT partition, which heimdall writes. That
  # initramfs mounts the root filesystem and starts stage 2 of the system profile. A switch
  # therefore takes effect without a new boot image, unless the kernel or its parameters changed.
  boot.initrd.enable = false;
  boot.loader.grub.enable = false;
  system.build.installBootLoader = mkDefault "${pkgs.coreutils}/bin/true";
  system.build.bootImage = mkBootImage {
    inherit (config.boot.kernelPackages) kernel;
    inherit (config.boot) kernelParams;
  };

  fileSystems."/" = {
    device = mkDefault "/dev/disk/by-label/NIXOS_NOTE8";
    fsType = mkDefault "ext4";
    options = [
      "noatime"
      "x-systemd.growfs"
    ];
  };

  hardware.firmware = [ firmware ];
  hardware.wirelessRegulatoryDatabase = true;

  zramSwap.enable = mkDefault true;

  # logind powers off on a short press by default. A phone's power key is pressed to wake the screen.
  services.logind.settings.Login = {
    HandlePowerKey = mkDefault "ignore";
    HandlePowerKeyLongPress = mkDefault "poweroff";
  };

  # Suspend works, but WiFi is off during it, and only the power key, the Bixby key, and the clock wake the
  # phone. Desktops suspend an idle device by default, so a configuration has to allow this.
  systemd.sleep.settings.Sleep = {
    AllowSuspend = mkDefault false;
    AllowHibernation = mkDefault false;
  };

  # The initramfs creates the USB network and leaves it running.
  systemd.network = {
    enable = true;
    wait-online.enable = mkDefault false;
    networks."10-usb0" = {
      matchConfig.Name = "usb0";
      address = [ "172.16.42.1/24" ];
      networkConfig = {
        DHCPServer = true;
        ConfigureWithoutCarrier = true;
        IPv6AcceptRA = false;
      };
      # The host must not route its own traffic through the phone.
      dhcpServerConfig = {
        PoolOffset = 2;
        PoolSize = 1;
        EmitDNS = false;
        EmitRouter = false;
      };
      linkConfig.RequiredForOnline = false;
    };
  };
  networking.networkmanager.unmanaged = [ "interface-name:usb0" ];
  networking.dhcpcd.denyInterfaces = [ "usb0" ];
  networking.firewall.interfaces.usb0.allowedUDPPorts = [ 67 ];
  # The kernel has the nftables modules that the firewall needs, but not all iptables matches.
  networking.nftables.enable = mkDefault true;

  systemd.services.greatlte-gpu = {
    description = "Clock the Mali-G71 from its PLL";
    wantedBy = [ "multi-user.target" ];
    before = [ "display-manager.service" ];
    unitConfig.ConditionPathExists = "/sys/kernel/debug/g3d_step";
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    # The steps are in clk-exynos8895.c: enable the PLL, switch clock, bridge clock, gates, lock the
    # PLL at 546 MHz, and select it. The GPU otherwise runs from the 26 MHz oscillator.
    script = ''
      for step in 1 2 3 6 7 5; do
        echo $step > /sys/kernel/debug/g3d_step
      done
      cd /sys/bus/platform/drivers/panfrost
      if [ -e 13900000.gpu ]; then echo 13900000.gpu > unbind; fi
      echo 13900000.gpu > bind
    '';
  };

  # The kernel keeps the internal storage active, also when nothing uses it. That takes about 140 mA. It now
  # sleeps after 0.2 seconds without access, and an access wakes it in 4 to 9 ms. A longer delay costs power
  # when the root filesystem is on it: after two seconds, small writes kept it awake for half of the time.
  services.udev.extraRules = ''
    ACTION=="add|bind", SUBSYSTEM=="scsi", ENV{DEVTYPE}=="scsi_device", KERNELS=="11120000.ufs", ATTR{power/autosuspend_delay_ms}="200", ATTR{power/control}="auto"
  '';

  # Above the default of NixOS, which is a mkDefault, and below a definition in the configuration.
  hardware.graphics.package = lib.mkOverride 900 (pkgs.callPackage ../mesa { });
  # Mesa compresses window buffers in blocks that are 32 pixels wide. The Mali-G71 draws tiles of 16,
  # so its jobs fail and leave holes in the windows. This turns the compression off.
  environment.sessionVariables.PAN_MESA_DEBUG = mkDefault "noafbc";

  # Each frequency change locks a CPU PLL again. schedutil's default rate limit follows from the
  # latency that the driver reports and gives about 300 changes per second.
  #
  # After a short pause, schedutil runs a task at the lowest frequency at first. Work for one frame then took
  # 17 ms instead of the 6 ms at full speed, and a frame lasts 16.7 ms. The higher minimum brings that to 8 ms.
  # It costs about 18 mA with the screen off, because idle cores have no power. Thermal limits still apply.
  systemd.services.greatlte-cpufreq = {
    description = "Limit the rate and the range of CPU frequency changes";
    wantedBy = [ "multi-user.target" ];
    serviceConfig.Type = "oneshot";
    script = ''
      for limit in /sys/devices/system/cpu/cpufreq/schedutil/rate_limit_us \
        /sys/devices/system/cpu/cpufreq/policy*/schedutil/rate_limit_us; do
        if [ -e "$limit" ]; then echo 20000 > "$limit"; fi
      done
      for policy in /sys/devices/system/cpu/cpufreq/policy*; do
        case $(cat "$policy/cpuinfo_max_freq") in
          1690000) echo 1053000 > "$policy/scaling_min_freq" ;; # Cortex-A53
          2314000) echo 1703000 > "$policy/scaling_min_freq" ;; # Mongoose M2
        esac
      done
    '';
  };
}
