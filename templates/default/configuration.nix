{
  system.stateVersion = "26.11";
  networking.hostName = "note8";

  # The first login is over SSH, so set the key before building the image.
  users.users.user = {
    isNormalUser = true;
    extraGroups = [
      "wheel"
      "networkmanager"
    ];
    openssh.authorizedKeys.keys = [ ];
  };
  # The account has no password, so sudo cannot ask for one.
  security.sudo.wheelNeedsPassword = false;

  services.openssh = {
    enable = true;
    settings.PasswordAuthentication = false;
  };

  networking.networkmanager.enable = true;

  nix.settings = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];
    # Lets nixos-rebuild --target-host copy unsigned store paths.
    trusted-users = [ "@wheel" ];
  };
}
