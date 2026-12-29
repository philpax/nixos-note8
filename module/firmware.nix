# WiFi, Bluetooth and audio firmware from the stock vendor image, as collected by the
# postmarketOS port, and the part of the power management firmware that changes the memory speed, from
# Samsung's kernel.
{
  binutils-unwrapped,
  fetchurl,
  postmarketos-note8,
  runCommand,
}:
let
  acpmDvfs = fetchurl {
    url = "https://raw.githubusercontent.com/exynos8895/android_kernel_samsung_universal8895/8d79a2d98eeb0100f890121dd5893b5d2e0b8d9c/firmware/exynos8895_acpm_dvfs.fw.ihex";
    hash = "sha256-jrDgWkhpwof5CJHid3VM4UIPNBRYXuXBYwMg6fWhseQ=";
  };
in
runCommand "greatlte-firmware" { } ''
  src=${postmarketos-note8}/rootfs-addons/firmware
  fw=$out/lib/firmware
  mkdir -p $fw/brcm
  # brcmfmac asks for the board name first, then for the generic one.
  for name in brcmfmac4361-pcie brcmfmac4361-pcie.samsung,greatlte; do
    cp $src/bcmdhd_sta.bin_b0 $fw/brcm/$name.bin
    cp $src/bcmdhd_clm.blob $fw/brcm/$name.clm_blob
    cp $src/nvram.txt_murata_r033_b0 $fw/brcm/$name.txt
  done
  cp $src/bcm4361B0_semco.hcd $fw/brcm/BCM4347B0.hcd
  cp $src/calliope_{sram,dram,iva}.bin $fw/
  ${binutils-unwrapped}/bin/objcopy -I ihex -O binary ${acpmDvfs} $fw/exynos8895_acpm_dvfs.fw
''
