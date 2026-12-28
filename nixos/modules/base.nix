# Base server configuration
{
  pkgs,
  lib,
  config,
  ...
}:
let
  cfg = config.machine.base;
in
{
  options.machine.base = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
    };
  };

  config = lib.mkIf cfg.enable {
    boot.kernelModules = [
      "wireguard"
      "ip_vs"
    ];

    # sysctl
    boot.kernel.sysctl = {
      "net.core.devconf_inherit_init_net" = 1;
    };

    # timezone
    time.timeZone = "Asia/Shanghai";
    networking.timeServers = [
      "ntp.aliyun.com"
      "time.apple.com"
      "time.asia.apple.com"
    ];

    # locale
    i18n.defaultLocale = "en_US.UTF-8";

    # system packages
    environment.systemPackages = with pkgs; [
      fd
      net-tools
      bind
      htop
      git
      ipvsadm
      file
      wget
      curl
      inetutils
      zsh
      tmux
      ripgrep
      iptables
      nftables
      tcpdump
      sops
      jq
      unzip
      zip
      wireguard-tools
      openssl
      sysstat
      iperf
      moreutils
      mtr
      nix-tree
      tree
      lsof
      python3
      age
      ssh-to-age
      nh
      e2fsprogs
    ];

    programs.nix-ld = {
      enable = true;
    };

    programs.ssh = {
      hostKeyAlgorithms = [ "+ssh-rsa" ];
    };

    # set XDG viarables
    environment.sessionVariables = rec {
      XDG_CACHE_HOME = "$HOME/.cache";
      XDG_CONFIG_HOME = "$HOME/.config";
      XDG_BIN_HOME = "$HOME/.local/bin";
      XDG_DATA_HOME = "$HOME/.local/share";
      XDG_STATE_HOME = "$HOME/.local/state";

      PATH = [ "${XDG_BIN_HOME}" ];
    };

    # set default editor to nvim
    programs.neovim = {
      enable = true;
      defaultEditor = true;
      vimAlias = true;
      viAlias = true;
    };

    # enable ssh
    services.openssh = {
      enable = true;
      settings = {
        PasswordAuthentication = false;
      };
    };

    # enable zsh
    programs.zsh = {
      enable = true;
      enableCompletion = true;
      enableGlobalCompInit = false;
      shellInit = ''
        bindkey -e
      '';
    };

    # configure tmux
    programs.tmux = {
      enable = true;
      clock24 = true;
      keyMode = "vi";
      extraConfig = ''
        set -s default-terminal 'screen-256color'
      '';
    };

    environment.enableAllTerminfo = true;
  };
}
