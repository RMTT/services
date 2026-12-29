{ config, lib, ... }:
let
  isK3sServer = config.services.k3s.enable && config.services.k3s.role == "server";
in
{
  sops.secrets = lib.mkMerge [
    {
      alloy-env = {
        sopsFile = ./secrets/env;
        format = "binary";
      };
    }
    (lib.mkIf isK3sServer {
      alloy-k3s-token = {
        sopsFile = ./secrets/k3s-token;
        mode = "0444";
        format = "binary";
      };
    })
  ];

  services.alloy = {
    enable = true;
    environmentFile = config.sops.secrets.alloy-env.path;
  };

  environment.etc = lib.mkMerge [
    {
      "alloy/node-exporter.alloy".source = ./node-exporter.alloy;
      "alloy/config.alloy".text = ''
        // endpoints
        prometheus.remote_write "metrics_service" {
          endpoint {
            url = sys.env("GCLOUD_HOSTED_METRICS_URL")
            basic_auth {
              username = sys.env("GCLOUD_HOSTED_METRICS_ID")
              password = sys.env("GCLOUD_RW_API_KEY")
            }
          }
        }

        loki.write "grafana_cloud_loki" {
            endpoint {
                url = sys.env("GCLOUD_HOSTED_LOGS_URL")
                basic_auth {
                    username = sys.env("GCLOUD_HOSTED_LOGS_ID")
                    password = sys.env("GCLOUD_RW_API_KEY")
                }
            }
        }


        // import other configs
        import.file "node_exporter" {
          filename = "/etc/alloy/node-exporter.alloy"
        }

        ${lib.optionalString isK3sServer ''
          import.file "k8s_monitor" {
            filename = "/etc/alloy/k8s-monitor.alloy"
          }
        ''}
      '';
    }
    (lib.mkIf isK3sServer {
      "alloy/k3s-token".source = config.sops.secrets.alloy-k3s-token.path;
      "alloy/k8s-monitor.alloy".source = ./k8s-monitor.alloy;
    })
  ];
}
