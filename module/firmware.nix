# WiFi, Bluetooth and audio firmware from the stock vendor image, as collected by the
# postmarketOS port, the part of the power management firmware that changes the memory speed, from
# Samsung's kernel, and the firmware of the video decoder, from the stock files that LineageOS uses.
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
  mfc = fetchurl {
    name = "greatlte-mfc_fw.bin";
    urls = [
      "https://codeberg.org/universal8895/proprietary_vendor_samsung/raw/commit/9cf67bc7994a40483c8b768ea727dcd0908aa73e/greatlte/proprietary/vendor/firmware/mfc_fw.bin"
      "https://raw.githubusercontent.com/8890q/proprietary_vendor_samsung/4ed49bc12141db5c30d3e5f299b54ad83d0d49f0/greatlte/proprietary/vendor/firmware/mfc_fw.bin"
    ];
    hash = "sha256-swX/4gDu4Pm4zF2ILN9NTfn9EIM+sUIY9gLnjZuSX4E=";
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
  cp ${mfc} $fw/s5p-mfc-v11.fw
  ${binutils-unwrapped}/bin/objcopy -I ihex -O binary ${acpmDvfs} $fw/exynos8895_acpm_dvfs.fw
''
