# WiFi, Bluetooth and audio firmware from the stock vendor image, as collected by the
# postmarketOS port.
{
  runCommand,
  postmarketos-note8,
}:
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
''
