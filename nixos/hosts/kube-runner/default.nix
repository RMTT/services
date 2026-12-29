{
  system.stateVersion = "26.11";
  users.users.mt.hashedPassword = "$y$j9T$lzgs19Wd4wTJZrfcu4Zcp0$0cBreYmJqGOMZBYU2KUN5w6l0AiFHEP.uu6FK.fm3T/";

  node = {
    infraIp = "198.19.20.3";
    externalIp = "147.224.143.231";
  };

  services.tailscale.enable = true;
  services.k3s = {
    enable = true;
    role = "agent";
  };
}
