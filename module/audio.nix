# Audio routing. The loudspeaker is on a different sound device than the earpiece and the headphones,
# and the ALSA profile describes both. Without it, PipeWire only finds the one that has no loudspeaker.
{ postmarketos-note8 }:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  # alsa-lib looks in a single directory, so the profile is added to the ones that it comes with. A
  # change to alsa-ucm-conf itself would rebuild everything that uses alsa-lib.
  ucm = pkgs.runCommand "greatlte-alsa-ucm-conf" { } ''
    cp -r --no-preserve=mode ${pkgs.alsa-ucm-conf}/share/alsa/ucm2 $out
    cp -r --no-preserve=mode ${postmarketos-note8}/rootfs-addons/usr-share-alsa-ucm2/. $out
  '';
  environment.ALSA_CONFIG_UCM2 = "${ucm}";
in
{
  # The codec only finds the supply of the microphones if its driver is loaded first.
  boot.extraModprobeConfig = "softdep snd_soc_cs47l92 pre: arizona-micsupp";

  systemd.user.services = lib.mkIf config.services.pipewire.enable {
    pipewire = { inherit environment; };
    wireplumber = { inherit environment; };
  };

  # WirePlumber ranks the earpiece, which is on the first sound device, above the loudspeaker.
  services.pipewire.wireplumber.extraConfig."50-greatlte-speaker"."monitor.alsa.rules" = [
    {
      matches = [ { "node.name" = "alsa_output.platform-sound.HiFi__Speaker__sink"; } ];
      actions.update-props = {
        "priority.session" = 1100;
        "priority.driver" = 1100;
      };
    }
  ];
}
