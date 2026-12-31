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

    sops = {
      age = {
        keyFile = "/var/lib/sops-nix/key.txt";
        generateKey = false;
        sshKeyPaths = [ ];
      };
      gnupg.sshKeyPaths = [ ];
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
        "ssh-mldsa87-p384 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"
        "ecdsa-sha2-nistp384 AAAAE2VjZHNhLXNoYTItbmlzdHAzODQAAAAIbmlzdHAzODQAAABhBMNqW33q3ZgVpxRTbbjcEflw6eQdvpvQ1ZpldUXPgmLrXU+z/DG36yYBMIIYNSzoJjzdUCvmj9v4wFfwaOpCy18M7wu35O6aGJCS01acjxkBFY9SBEftwMRjvFwGVJZXPw=="
        "ssh-mldsa87-p384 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"
        "ecdsa-sha2-nistp384 AAAAE2VjZHNhLXNoYTItbmlzdHAzODQAAAAIbmlzdHAzODQAAABhBD3UYreyO9/NwfB888Mkg4dNIIM6h8Ul1fGJb1wVz+ggWGQikO1qs21tqEawZvpkcI/SeVKqZJpZUXrMhp/GikP45hxLPFMGSpFcv1ei4aT3/Q7UJwsZSw+AoA4DaCjuqg=="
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
