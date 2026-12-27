{
  inputs.nixos-note8.url = "github:philpax/nixos-note8";

  outputs =
    { nixos-note8, ... }:
    {
      nixosConfigurations.note8 = nixos-note8.inputs.nixpkgs.lib.nixosSystem {
        modules = [
          nixos-note8.nixosModules.default
          ./configuration.nix
        ];
      };
    };
}
