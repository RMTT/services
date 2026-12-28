{
  nixpkgs,
  ...
}@inputs:
let
  ownModules = builtins.attrValues (import ./modules);
  commonModules = ownModules ++ [
    inputs.sops-nix.nixosModules.sops
    inputs.determinate.nixosModules.default
    (
      { lib, ... }:
      {
        nix.registry = lib.mkForce (lib.mapAttrs (_: value: { flake = value; }) inputs);
      }
    )
  ];

  mkNode =
    name:
    {
      extraModules ? [ ],
    }:
    {
      imports = extraModules ++ [
        ./hosts/${name}
      ];
    };
in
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
      imports = commonModules;
      networking.hostName = lib.mkDefault name;
      deployment = {
        targetUser = lib.mkDefault "mt";
        buildOnTarget = lib.mkDefault true;
      };
    };

  oracle = mkNode "oracle" {
    extraModules = [
      {
        deployment.targetHost = "oracle.rmtt.host";
      }
    ];
  };
  kube-runner = mkNode "kube-runner" {
    extraModules = [
      {
        deployment.targetHost = "kube-runner.rmtt.host";
      }
    ];
  };
}
