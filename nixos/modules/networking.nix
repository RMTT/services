{ lib, ... }:
{
  networking = {
    iproute2.enable = true;
    nftables.enable = true;
    useNetworkd = true;
    firewall = {
      enable = true;
      checkReversePath = "loose";
      logRefusedConnections = false;
      logRefusedUnicastsOnly = false;
      allowedUDPPorts = [
        67 # DHCP
        68 # DHCP
      ];
    };
  };

  systemd.network.wait-online.anyInterface = true;
  services.resolved.enable = true;

  boot.kernel.sysctl = {
    "net.core.devconf_inherit_init_net" = 1;
    "net.ipv4.conf.all.forwarding" = true;
    "net.ipv6.conf.all.forwarding" = lib.mkDefault 1;
    "net.ipv4.conf.all.route_localnet" = lib.mkDefault 1;
  };
}
