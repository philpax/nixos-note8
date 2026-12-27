# Charging policy: USB PD up to 9 V, a current limit for each type of source, and less current for a
# hot or cold battery. The kernel driver only keeps the charger's watchdog alive.
{ greatlte-charging }:
{ ... }:
{
  systemd.services.greatlte-charging = {
    description = "Charging policy for the Galaxy Note 8";
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      ExecStart = "${greatlte-charging}/bin/greatlte-charging";
      # The charger keeps its limits when the policy stops, so return to the USB default.
      ExecStopPost = "${greatlte-charging}/bin/greatlte-charging-reset";
      Restart = "always";
      RestartSec = 5;
    };
  };

  # `charger` shows the source, its offers, and the battery state.
  environment.systemPackages = [ greatlte-charging ];
}
