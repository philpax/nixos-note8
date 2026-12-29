# The OpenGL driver of Waydroid with shader derivatives that work on the Mali-G71, as in default.nix. Without
# them, Android draws large text as solid blocks. Only libgallium_dri.so is replaced, so the version has to be the
# one in Waydroid's vendor image.
{
  lib,
  pkgs,
  androidPkgs,
}:
let
  inherit (androidPkgs) stdenv;
  version = "26.0.8";
  src = pkgs.fetchurl {
    url = "https://archive.mesa3d.org/mesa-${version}.tar.xz";
    hash = "sha256-yvHABhpo6I36dJZ6fngMDoXWW2xOM0zWkJWl3FSteLw=";
  };
  patches = [ ./patches/android-0001-pan-bi-Use-DELTA-DAVG-for-derivatives-on-G71.patch ];

  pythonInputs = with pkgs.python3Packages; [
    python
    packaging
    mako
    ply
    pyyaml
  ];
  nativeBuildInputs = [
    pkgs.meson
    pkgs.ninja
    pkgs.pkg-config
    pkgs.bison
    pkgs.flex
    pkgs.glslang
  ]
  ++ pythonInputs;

  drivers = [
    (lib.mesonOption "gallium-drivers" "panfrost")
    (lib.mesonOption "vulkan-drivers" "")
    (lib.mesonBool "b_ndebug" true)
    (lib.mesonEnable "zlib" true)
  ];

  # This version of Mesa does not support LLVM 23.
  llvmPackages = pkgs.llvmPackages_22;

  # The driver contains shaders that these compile during the build.
  tools = pkgs.stdenv.mkDerivation {
    pname = "mesa-android-tools";
    inherit version src patches;
    inherit nativeBuildInputs;
    buildInputs = with pkgs; [
      libdrm
      elfutils
      zlib
      llvmPackages.clang
      llvmPackages.clang-unwrapped
      llvmPackages.libllvm
      mesa-libclc
      (spirv-llvm-translator.override { inherit (llvmPackages) llvm; })
      spirv-tools
    ];
    # The same files as libclc under another name.
    postPatch = ''
      patchShebangs .
      substituteInPlace meson.build --replace-fail "dependency('libclc')" "dependency('mesa-libclc')" \
        --replace-fail "'clang-cpp', dirs : llvm_libdir" "'clang-cpp'"
    '';
    mesonAutoFeatures = "disabled";
    preConfigure = "PATH=${lib.getDev llvmPackages.libllvm}/bin:$PATH";
    mesonFlags = drivers ++ [
      (lib.mesonOption "platforms" "")
      (lib.mesonBool "opengl" false)
      (lib.mesonEnable "llvm" true)
      (lib.mesonEnable "shared-llvm" true)
      (lib.mesonEnable "spirv-tools" true)
      (lib.mesonOption "tools" "panfrost")
      (lib.mesonBool "install-mesa-clc" true)
      (lib.mesonBool "install-precomp-compiler" true)
    ];
  };

  androidLibdrm = stdenv.mkDerivation {
    pname = "libdrm-android";
    inherit (pkgs.libdrm) version src;
    nativeBuildInputs = [
      pkgs.meson
      pkgs.ninja
      pkgs.pkg-config
      pkgs.python3
    ];
    mesonFlags =
      map (name: lib.mesonEnable name false) [
        "intel"
        "radeon"
        "amdgpu"
        "nouveau"
        "vmwgfx"
        "omap"
        "exynos"
        "freedreno"
        "tegra"
        "vc4"
        "etnaviv"
        "cairo-tests"
        "man-pages"
        "valgrind"
      ]
      ++ [ (lib.mesonBool "tests" false) ];
  };

  # The compiler links the shared unwinder, which Android does not have, unless this comes first.
  staticUnwinder = pkgs.runCommand "libunwind-android-static" { } ''
    install -Dm644 -t $out/lib ${lib.getLib androidPkgs.llvmPackages.libunwind}/lib/libunwind.a
  '';
in
stdenv.mkDerivation {
  pname = "mesa-waydroid";
  inherit version src patches;
  nativeBuildInputs = nativeBuildInputs ++ [ tools ];
  buildInputs = [
    androidLibdrm
    (androidPkgs.zlib.override { shared = false; })
  ];
  env = {
    # Android 10 and later use normal thread-local storage, but clang assumes an older version.
    NIX_CFLAGS_COMPILE = "-fno-emulated-tls";
    # Android has another version of the C++ library.
    NIX_CFLAGS_LINK = "-static-libstdc++ -L${staticUnwinder}/lib";
  };
  postPatch = "patchShebangs .";
  mesonAutoFeatures = "disabled";
  mesonFlags = drivers ++ [
    (lib.mesonOption "platforms" "android")
    # The headers of Android include both stdatomic.h and the C++ version.
    (lib.mesonOption "cpp_std" "gnu++23")
    (lib.mesonOption "platform-sdk-version" "33")
    (lib.mesonBool "android-stub" true)
    (lib.mesonEnable "egl" true)
    (lib.mesonEnable "gles1" true)
    (lib.mesonEnable "gles2" true)
    (lib.mesonEnable "shader-cache" true)
    (lib.mesonOption "egl-lib-suffix" "_mesa")
    (lib.mesonOption "gles-lib-suffix" "_mesa")
    (lib.mesonOption "mesa-clc" "system")
    (lib.mesonOption "precomp-compiler" "system")
  ];
  installPhase = ''
    runHook preInstall
    install -Dm644 -t $out/lib64 $(find . -name libgallium_dri.so)
    ${pkgs.patchelf}/bin/patchelf --remove-rpath $out/lib64/libgallium_dri.so
    $STRIP --strip-unneeded $out/lib64/libgallium_dri.so
    ${pkgs.nukeReferences}/bin/nuke-refs $out/lib64/libgallium_dri.so
    runHook postInstall
  '';
  # The paths in the library are for Android.
  dontFixup = true;
}
