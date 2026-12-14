{ pkgs, ... }: {

  networking = {
    # useDHCP = true;
    networkmanager.enable = true;
  };

  # Tailscale owns the default DNS route, so LAN-only wrb.bz names would
  # never reach the router. resolved sends that zone to it instead.
  services.resolved = {
    enable = true;
    settings.Resolve = {
      DNS = [ "192.168.8.1" ];
      Domains = [ "~wrb.bz" ];
      MulticastDNS = "no";
    };
  };

  programs.tmux = {
    enable = true;
    newSession = true;
    terminal = "tmux-direct";
  };
  programs.ssh.startAgent = true;
  services.emacs.enable = false;

  # environment.etc = {
  #   "wireplumber/bluetooth.lua.d/51-bluez-config.lua".text = ''
  #     bluez_monitor.properties = {
  #       ["bluez5.enable-sbc-xq"] = true,
  #       ["bluez5.enable-msbc"] = true,
  #       ["bluez5.enable-hw-volume"] = true,
  #       ["bluez5.headset-roles"] = "[ hsp_hs hsp_ag hfp_hf hfp_ag ]"
  #     }
  #   '';
  # };

  # Allows connect iOS devices
  services.usbmuxd = {
    enable = true;
    package = pkgs.usbmuxd2;
  };

  programs.gamescope = {
    enable = false;
    capSysNice = true;
  };

  environment.systemPackages = with pkgs; [
    cassette
    droidcam
    fira
    fira-code
    fira-mono
    glow
    kooha
    ledger-live-desktop
    libimobiledevice
    mpv
    # obs-studio
    # obs-studio-plugins.obs-backgroundremoval
    pandoc
    telegram-desktop
    tessen
    trivy
    # webcord
  ];

  programs.wireshark.enable = true;
}
