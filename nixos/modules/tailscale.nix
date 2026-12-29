{ config, lib, ... }:
let
  enabled = config.services.tailscale.enable;
  hasInfraIp = enabled && config.node.infraIp != null;
in
{
  boot.kernelModules = lib.mkIf hasInfraIp [ "dummy" ];
  networking.firewall.trustedInterfaces = lib.mkIf enabled [
    config.services.tailscale.interfaceName
  ];

  systemd.network = lib.mkIf hasInfraIp {
    netdevs."10-godel" = {
      netdevConfig = {
        Kind = "dummy";
        Name = "godel";
      };
    };
    networks."10-godel" = {
      matchConfig.Name = "godel";
      address = [ "${config.node.infraIp}/32" ];
      networkConfig = {
        LinkLocalAddressing = "no";
      };
      linkConfig = {
        RequiredForOnline = "no";
      };
    };
  };

  services.tailscale = {
    openFirewall = lib.mkIf enabled (lib.mkDefault true);
    useRoutingFeatures = lib.mkIf enabled (lib.mkDefault "both");
    extraSetFlags = lib.mkIf enabled (
      [ "--accept-routes" ]
      ++ lib.optional (config.node.infraIp != null) "--advertise-routes=${config.node.infraIp}/32"
    );
  };
}
