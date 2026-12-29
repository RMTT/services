{ config, ... }:
let
  zones = [
    "rmtt.tech"
    "rmtt.host"
  ];
  mkZoneFile =
    zone:
    let
      content = ''
        $TTL 3600
        @   IN  SOA ns1.${zone}. admin.${zone}. (
                    2026071201 ; Serial
                    86400      ; Refresh
                    7200       ; Retry
                    3600000    ; Expire
                    3600 )     ; Minimum TTL
        @   IN  NS  ns1.${zone}.
        ns1 IN  A   ${config.node.infraIp}
      '';
    in
    builtins.replaceStrings [ "\n" ] [ "\\n" ] content;
in
{
  sops.secrets.bind-keys = {
    sopsFile = ./secrets/bind-keys.conf.enc;
    format = "binary";
    owner = "named";
  };

  systemd.tmpfiles.rules = [
    "d /var/lib/bind 0770 named named - -"
  ]
  ++ map (zone: "f+ /var/lib/bind/db.${zone} 0644 named named - ${mkZoneFile zone}") zones;

  services.bind = {
    enable = true;
    ipv4Only = true;
    listenOn = [ config.node.infraIp ];
    extraConfig = ''include "${config.sops.secrets.bind-keys.path}";'';
    checkConfig = false;
    zones = map (zone: {
      name = zone;
      master = true;
      file = "/var/lib/bind/db.${zone}";
      extraConfig = ''
        allow-update { key terraform-key. ;};
      '';
    }) zones;
  };
}
