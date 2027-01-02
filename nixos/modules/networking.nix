{ lib, ... }:
{
  networking = {
    iproute2.enable = true;
    nftables.enable = true;
    useNetworkd = true;
    firewall = {
      enable = true;
      # Required for Tailscale subnet routing (nixos/modules/tailscale.nix)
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
    # Disable loopback routing to prevent routed traffic from reaching 127.0.0.0/8 listeners
    "net.ipv4.conf.all.route_localnet" = lib.mkDefault 0;
  };
}
