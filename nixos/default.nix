{
  nixpkgs,
  ...
}@inputs:
let
  ownModules = builtins.attrValues (import ./modules);
  commonModules = ownModules ++ [
    inputs.sops-nix.nixosModules.sops
    inputs.home-manager.nixosModules.home-manager
    inputs.determinate.nixosModules.default
    (
      { config, lib, ... }:
      {
        nix.registry = lib.mkForce (lib.mapAttrs (_: value: { flake = value; }) inputs);
        home-manager = {
          useGlobalPkgs = true;
          useUserPackages = true;
          sharedModules = [
            inputs.sops-nix.homeManagerModules.sops
            inputs.rex.homeManagerModules.default
            {
              home.stateVersion = lib.mkDefault config.system.stateVersion;
            }
          ];
        };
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
        home-manager.users.mt = import ./home-server.nix;
      }
    ];
  };
  kube-runner = mkNode "kube-runner" {
    extraModules = [
      {
        deployment.targetHost = "kube-runner.rmtt.host";
        home-manager.users.mt = import ./home-server.nix;
      }
    ];
  };
}
