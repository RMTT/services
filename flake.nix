{
  description = "Infrastructure configuration (Kubernetes, Terraform, and NixOS)";

  nixConfig = {
    extra-substituters = [
      "https://nix-community.cachix.org"
      "https://mts-flakes.cachix.org"
      "https://install.determinate.systems"
    ];
    extra-trusted-public-keys = [
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
      "mts-flakes.cachix.org-1:Gk59/na1GIp86A3aQODDwSDti43n+gIereKJ6a12dpk="
      "cache.flakehub.com-3:hJuILl5sVK4iKm86JzgdXW12Y2Hwd5G07qKtHTOcDCM="
    ];
  };

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";

    determinate.url = "https://flakehub.com/f/DeterminateSystems/determinate/3";

    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    colmena = {
      url = "github:nix-community/colmena";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.stable.follows = "nixpkgs";
    };

    git-hooks = {
      url = "github:cachix/git-hooks.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      flake-utils,
      colmena,
      git-hooks,
      ...
    }@inputs:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin"
      ];
    in
    {
      colmenaHive = colmena.lib.makeHive (import ./nixos inputs);
      nixosConfigurations = self.colmenaHive.nodes;
    }
    // flake-utils.lib.eachSystem systems (
      system:
      let
        pkgs = import nixpkgs {
          inherit system;
          config = {
            allowUnfree = true;
          };
        };
        git-hooks-check = import ./git-hooks.nix { inherit pkgs git-hooks; };
      in
      {
        checks = {
          pre-commit-check = git-hooks-check;
        };

        devShells.default = pkgs.mkShellNoCC {
          packages = [
            pkgs.colmena
          ];
          env = {
            SOPS_AGE_KEY_CMD = "age-plugin-yubikey --identity";
          };
          shellHook = ''
            export PATH="$(git rev-parse --show-toplevel 2>/dev/null || printf '%s' "$PWD")/.bin:$PATH"
            ${git-hooks-check.shellHook}
          '';
        };
      }
    );
}
