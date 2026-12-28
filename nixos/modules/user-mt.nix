{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.machine.users.mt;
in
{
  options.machine.users.mt = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
    };
    hashedPassword = lib.mkOption {
      type = lib.types.str;
    };
  };

  config = lib.mkIf cfg.enable {
    # main user
    security.sudo = {
      wheelNeedsPassword = false;
    };
    users.mutableUsers = true;
    users.groups.mt = {
      gid = 1000;
    };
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
      hashedPassword = cfg.hashedPassword;
      openssh.authorizedKeys.keys = [
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHBjkW0ansGOkZCBkjyf5RArK+Amtxw7W/FeNV6GaRfG openpgp:0x15215C93"
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIJoQj9dPYf23MvOYEZlC3fdTaTg08YPsUF49ZmS1Btl"
      ];
    };

  };
}
