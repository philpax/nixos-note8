# Mesa with shader derivatives that work on the Mali-G71. Without them, GTK 4 draws no text and Firefox
# draws rounded corners and shadows as blurred squares. Both patches are in Mesa's main branch, and the
# second is adapted to 26.3.
#
# Only the drivers that the phone can use are built, since this version is in no binary cache.
{ lib, mesa }:
(mesa.override {
  galliumDrivers = [
    "panfrost"
    "llvmpipe"
    "softpipe"
  ];
  vulkanDrivers = [
    "panfrost"
    "swrast"
  ];
  vulkanLayers = [ "device-select" ];
}).overrideAttrs
  (old: {
    patches = old.patches ++ [
      ./patches/0001-pan-bi-prepare-for-G71-DELTA-DAVG-instructions.patch
      ./patches/0002-pan-bi-Use-DELTA-DAVG-for-derivatives-on-G71.patch
    ];
    # None of the drivers above has VA-API.
    mesonFlags = old.mesonFlags ++ [ (lib.mesonEnable "gallium-va" false) ];
  })
