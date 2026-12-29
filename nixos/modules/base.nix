{
  pkgs,
  lib,
  modulesPath,
  ...
}:
{
  imports = [
    (modulesPath + "/virtualisation/oci-common.nix")
  ];

  options.node = {
    infraIp = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = "Private infrastructure IP assigned to the dummy godel interface and advertised over Tailscale.";
    };
    externalIp = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = "Public IP used as k3s node-external-ip and flannel external endpoint.";
    };
  };

  config = {
    oci.efi = true;
    nixpkgs.hostPlatform = "aarch64-linux";
    nixpkgs.config.allowUnfree = true;

    boot.kernelParams = [ "net.ifnames=0" ];
    boot.kernelModules = [
      "wireguard"
      "ip_vs"
    ];

    nix = {
      channel.enable = false;
      optimise.automatic = true;
      gc.automatic = true;
      settings = {
        experimental-features = [
          "nix-command"
          "flakes"
        ];
        trusted-users = [ "mt" ];
        substituters = lib.mkAfter [
          "https://nix-community.cachix.org"
          "https://mts-flakes.cachix.org"
        ];
        trusted-public-keys = lib.mkAfter [
          "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
          "mts-flakes.cachix.org-1:Gk59/na1GIp86A3aQODDwSDti43n+gIereKJ6a12dpk="
        ];
      };
    };

    sops.age.generateKey = false;

    # timezone
    time.timeZone = "Asia/Shanghai";
    networking.timeServers = [
      "ntp.aliyun.com"
      "time.apple.com"
      "time.asia.apple.com"
    ];

    # locale
    i18n.defaultLocale = "en_US.UTF-8";

    # main user
    security.sudo.wheelNeedsPassword = false;
    users.mutableUsers = true;
    users.groups.mt.gid = 1000;
    users.users.mt = {
      isNormalUser = true;
      linger = true;
      home = "/home/mt";
      description = "mt";
      group = "mt";
      uid = 1000;
      extraGroups = [
        "wheel"
        "users"
      ];
      openssh.authorizedKeys.keys = [
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHBjkW0ansGOkZCBkjyf5RArK+Amtxw7W/FeNV6GaRfG openpgp:0x15215C93"
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIJoQj9dPYf23MvOYEZlC3fdTaTg08YPsUF49ZmS1Btl"
      ];
    };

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

    programs.nix-ld.enable = true;

    programs.ssh.hostKeyAlgorithms = [ "+ssh-rsa" ];

    # set XDG variables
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
      settings.PasswordAuthentication = false;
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

    services.vnstat.enable = true;
    services.fail2ban.enable = true;
  };
}
