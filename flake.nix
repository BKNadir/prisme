{
  description = "Prisme desktop environment for NixOS";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = { self, nixpkgs }: {
    nixosModules.default = import ./nixos/prisme.nix;
    nixosConfigurations.prisme = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = [ ./nixos/demo.nix ];
    };
  };
}
