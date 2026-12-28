{
  lib,
  config,
  pkgs,
  ...
}:
let
  cfg = config.machine.networking;
in
{
  imports = [ ./firewall.nix ];
  options = {
    machine.networking = {
      enable = lib.mkOption {
        type = lib.types.bool;
        default = true;
      };
    };
  };

  config = lib.mkIf cfg.enable {
    networking.iproute2.enable = true;
    networking.nftables.enable = true;
    networking.useNetworkd = true;
    systemd.network.wait-online.anyInterface = true;

    boot.kernel.sysctl = {
      "net.ipv4.conf.all.forwarding" = true;
      "net.ipv6.conf.all.forwarding" = lib.mkDefault 1;
      "net.ipv4.conf.all.route_localnet" = lib.mkDefault 1;
    };

    services.resolved.enable = true;
  };
}
