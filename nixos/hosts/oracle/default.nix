{
  pkgs,
  lib,
  config,
  ...
}:
{
  imports = [
    ./dns.nix
  ];

  system.stateVersion = "26.05";
  users.users.mt.hashedPassword = "$y$j9T$3ODPssSOIWrWgJA15q8P1.$eUp2hFhQ4D6Gujz8twXsb3NFNoRB/OkGh5FSKTuOFA5";

  node = {
    infraIp = "198.19.20.1";
    externalIp = "147.224.201.181";
  };

  services.tailscale.enable = true;
  services.k3s = {
    enable = true;
    role = "server";
  };

  sops.secrets.tunnel = {
    sopsFile = ./secrets/tunnel;
    format = "binary";
  };

  systemd.services.cloudflare-tunnel = {
    description = "Cloudflare Tunnel";
    after = [ "network.target" ];
    wantedBy = [ "multi-user.target" ];

    serviceConfig = {
      ExecStart = "${lib.getExe pkgs.cloudflared} tunnel run --token-file ${config.sops.secrets.tunnel.path}";
      Restart = "on-failure";
      RestartSec = "5s";
    };
  };
}
