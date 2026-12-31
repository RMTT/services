{
  nixpkgs,
  sops-nix,
  determinate,
  ...
}@inputs:
{
  meta = {
    nixpkgs = import nixpkgs {
      system = "aarch64-linux";
      config.allowUnfree = true;
    };
  };

  defaults =
    { name, lib, ... }:
    {
      imports = [
        sops-nix.nixosModules.sops
        determinate.nixosModules.default
        ./modules/base.nix
        ./modules/networking.nix
        ./modules/tailscale.nix
        ./modules/k3s
        ./modules/alloy
      ];

      nix.registry = lib.mkForce (lib.mapAttrs (_: value: { flake = value; }) inputs);
      networking.hostName = lib.mkDefault name;
      deployment = {
        targetHost = lib.mkDefault "${name}.rmtt.host";
        targetUser = lib.mkDefault "mt";
        buildOnTarget = lib.mkDefault true;
        keys."key.txt" = {
          destDir = "/var/lib/sops-nix";
          user = "root";
          group = "root";
          permissions = "0400";
          uploadAt = "pre-activation";
          keyCommand = [
            "colmena-sops-key"
            "nixos-${name}"
          ];
        };
      };
    };

  oracle = ./hosts/oracle;
  kube-runner = ./hosts/kube-runner;
}
