{
  pkgs,
  config,
  lib,
  ...
}:
let
  enabled = config.services.k3s.enable;
  isServer = enabled && config.services.k3s.role == "server";
  isAgent = enabled && config.services.k3s.role == "agent";
  cluster = "public";
  region = "oracle";
  serverUrl = "https://k3s-master.infra.rmtt.host:6443";
  clusterCidr = "10.42.0.0/16";
  k3sConfig = {
    node-label = [ "topology.kubernetes.io/region=${region}" ];
    token-file = "${config.sops.secrets.k3s-token.path}";
    node-ip = config.node.infraIp;
    kube-proxy-arg = [ "nodeport-addresses=${config.node.infraIp}/24" ];
  }
  // lib.optionalAttrs (config.node.externalIp != null) {
    node-external-ip = config.node.externalIp;
  }
  // lib.optionalAttrs isAgent {
    server = serverUrl;
  }
  // lib.optionalAttrs isServer {
    flannel-backend = "wireguard-native";
    flannel-external-ip = true;
    # always use node-ip as api server address
    advertise-address = config.node.infraIp;
    cluster-init = true;
    supervisor-metrics = true;
    cluster-cidr = clusterCidr;
    service-cidr = "10.43.0.0/16";
    service-node-port-range = "80-32767";
    write-kubeconfig-mode = "0600";
    tls-san = [
      serverUrl
    ];

    disable = [
      "servicelb"
      "traefik"
    ];

    etcd-s3 = true;
    etcd-s3-endpoint = "s3.us-east-005.backblazeb2.com";
    etcd-s3-bucket = "mts-k3s-etcd-backup";
    etcd-s3-folder = cluster;
    etcd-s3-insecure = false;
    etcd-s3-retention = "15";
    etcd-snapshot-schedule-cron = "0 * * * *"; # every hour
  };

  yaml = pkgs.formats.yaml { };
in
{
  assertions = [
    {
      assertion = !enabled || config.node.infraIp != null;
      message = "node.infraIp must be set when services.k3s.enable is true";
    }
  ];

  sops.secrets = lib.mkMerge [
    (lib.mkIf enabled {
      k3s-token = {
        mode = "0400";
        sopsFile = ./secrets/k3s-token;
        format = "binary";
      };
      k3s-env = {
        mode = "0400";
        sopsFile = ./secrets/k3s-env;
        format = "binary";
      };
      restic-pass = {
        sopsFile = ../../hosts/${config.networking.hostName}/secrets/restic-pass.enc;
        format = "binary";
      };
      restic-repo = {
        sopsFile = ../../hosts/${config.networking.hostName}/secrets/restic-repo.enc;
        format = "binary";
      };
      restic-env = {
        sopsFile = ../../hosts/${config.networking.hostName}/secrets/restic-env.enc;
        format = "binary";
      };
    })
    (lib.mkIf isServer {
      flux-age = {
        mode = "0400";
        sopsFile = ./secrets/flux-age;
        format = "binary";
      };
    })
  ];

  services.k3s = {
    configPath = lib.mkIf enabled (yaml.generate "k3s-config" k3sConfig);
    environmentFile = lib.mkIf enabled config.sops.secrets.k3s-env.path;
    manifests = lib.mkIf isServer {
      flux-age.source = config.sops.secrets.flux-age.path;
    };
  };

  services.restic.backups = lib.mkIf enabled {
    k3s = {
      paths = [ "/var/lib/rancher/k3s/storage" ];
      # Exclude CNPG PostgreSQL data directories (backed up natively by CNPG with WAL archiving)
      extraBackupArgs = [ "--exclude-if-present=PG_VERSION" ];
      initialize = true;
      passwordFile = config.sops.secrets.restic-pass.path;
      repositoryFile = config.sops.secrets.restic-repo.path;
      environmentFile = config.sops.secrets.restic-env.path;
      timerConfig = {
        OnCalendar = "*-*-* 00/4:00:00";
        Persistent = true;
      };
      pruneOpts = [
        "--keep-daily 7"
        "--keep-last 7"
      ];
    };
  };

  networking.firewall = lib.mkIf enabled {
    allowedUDPPorts = [ 51820 ]; # for wireguard-native
    extraInputRules = lib.concatStringsSep "\n" (
      [
        # Allow local pods to reach NodeLocalDNS (hostNetwork) on TCP/UDP 53
        ''iifname "cni0" ip saddr ${clusterCidr} ip daddr { 169.254.20.10, 10.43.0.10 } meta l4proto { tcp, udp } th dport 53 accept''
        # Allow pods (e.g. metrics-server) to scrape kubelet metrics on node-ip
        ''iifname { "cni0", "flannel-wg" } ip saddr ${clusterCidr} ip daddr ${config.node.infraIp} tcp dport 10250 accept''
      ]
      ++ lib.optional isServer
        # Allow pods to reach the k3s API server listening on node-ip
        ''iifname { "cni0", "flannel-wg" } ip saddr ${clusterCidr} ip daddr ${config.node.infraIp} tcp dport 6443 accept''
    );
  };

  systemd.services.k3s = lib.mkIf (isAgent && config.services.tailscale.enable) {
    after = [
      "tailscaled.service"
      "tailscaled-set.service"
    ];
    wants = [ "tailscaled.service" ];
  };
}
