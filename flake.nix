{
  description = "NixOS hardware support for the Samsung Galaxy Note 8 (greatlte, SM-N950F)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    # Source of the kernel patches, the uniLoader port and the device firmware.
    postmarketos-note8 = {
      url = "github:athulkrishnan97/postmarketos-note8-RIL";
      flake = false;
    };
    uniloader-source = {
      url = "github:ivoszbg/uniLoader/e8466561575ed4e2e23217b54b751ea30273549e";
      flake = false;
    };
  };

  outputs =
    {
      nixpkgs,
      postmarketos-note8,
      uniloader-source,
      ...
    }:
    let
      buildSystem = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${buildSystem};
      # The kernel and bootloader are cross-compiled. Everything else comes from the aarch64 cache.
      cross = pkgs.pkgsCross.aarch64-multiplatform;
      aarch64Static = nixpkgs.legacyPackages.aarch64-linux.pkgsStatic;

      # Not callPackage: NixOS overrides the arguments of linuxManualConfig.
      kernel = import ./kernel {
        inherit (cross) linux_7_4;
        # The kernel builds its own core library, so a compiler without one for aarch64 is enough. The
        # cross compiler that includes it is not in the cache.
        linuxManualConfig = cross.linuxManualConfig.override {
          inherit (pkgs) rustc-unwrapped rust-bindgen-unwrapped rustPlatform;
        };
      };
      firmware = pkgs.callPackage ./module/firmware.nix { inherit postmarketos-note8; };
      waydroidMesa = pkgs.callPackage ./mesa/android.nix {
        # nixpkgs' other toolchain for Android has the license of Google's SDK, which each user has to accept.
        androidPkgs = import nixpkgs {
          localSystem = buildSystem;
          crossSystem = {
            config = "aarch64-unknown-linux-android";
            androidSdkVersion = "30";
            androidNdkVersion = "30";
            useAndroidPrebuilt = false;
            useLLVM = true;
          };
        };
      };
      mkBootImage = pkgs.callPackage ./boot-image {
        initramfs = pkgs.callPackage ./initramfs { inherit (aarch64Static) busybox runCommandCC; };
        uniloader = cross.callPackage ./uniloader {
          src = uniloader-source;
          inherit postmarketos-note8;
        };
      };
    in
    {
      nixosModules.default = import ./module {
        inherit
          kernel
          firmware
          mkBootImage
          waydroidMesa
          postmarketos-note8
          ;
        buildPkgs = pkgs;
      };

      packages.${buildSystem} = {
        inherit kernel firmware waydroidMesa;
        # Stops in the initramfs with a shell on USB. It needs no root filesystem.
        debug-boot-image = mkBootImage {
          inherit kernel;
          kernelParams = import ./kernel/params.nix ++ [
            "loglevel=6"
            "note8.shell"
          ];
        };
      };

      templates.default = {
        path = ./templates/default;
        description = "NixOS configuration for a Galaxy Note 8";
      };
    };
}
