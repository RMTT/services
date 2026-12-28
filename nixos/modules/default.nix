{
  base = ./base.nix;
  opengpg = ./opengpg.nix;
  nix-config = ./nix-config.nix;
  mt = ./user-mt.nix;
  networking = ./networking.nix;
  firewall = ./firewall.nix;
  preset-firewall = ./preset-firewall.nix;
  godel = ./godel;
  secrets = ./secrets;
  services = ./services;
}
