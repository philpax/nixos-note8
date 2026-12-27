# uniLoader with the greatlte port. The kernel, device tree and initramfs are embedded at build
# time, so this returns a function of them.
{
  stdenv,
  buildPackages,
  src,
  postmarketos-note8,
}:
{
  image,
  dtb,
  ramdisk,
}:
stdenv.mkDerivation {
  pname = "uniloader-greatlte";
  version = "0-unstable-${src.shortRev}";
  inherit src;

  patches = [ "${postmarketos-note8}/aports/uniloader-samsung-greatlte/greatlte.patch" ];

  depsBuildBuild = [ buildPackages.stdenv.cc ];
  nativeBuildInputs = [
    buildPackages.lz4
    buildPackages.bison
    buildPackages.flex
  ];

  hardeningDisable = [ "all" ];
  makeFlags = [
    "ARCH=aarch64"
    "CROSS_COMPILE=${stdenv.cc.targetPrefix}"
  ];

  postPatch = "patchShebangs scripts";

  configurePhase = ''
    runHook preConfigure
    mkdir -p blob
    lz4 -l -9 -f -q ${image} blob/Image
    cp ${dtb} blob/dtb
    cp ${ramdisk} blob/ramdisk
    chmod u+w blob/*
    make $makeFlags greatlte_defconfig
    runHook postConfigure
  '';

  installPhase = ''
    runHook preInstall
    install -Dm644 uniLoader $out
    runHook postInstall
  '';

  dontFixup = true;
}
