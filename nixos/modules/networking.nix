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
      # Trusted subnets: home LAN, homelab, infra, and Tailscale
      extraInputRules = ''
        ip saddr { 192.168.6.1/24, 198.19.19.1/24, 198.19.198.1/24, 198.19.20.1/24, 100.64.0.0/10 } accept
        ip6 saddr { fd7a:115c:a1e0::/48 } accept
      '';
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
