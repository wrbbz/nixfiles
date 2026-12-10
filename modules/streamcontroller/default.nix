{ config, lib, ... }:

let inherit (lib) types mkIf mkOption;
in {
  options.my-config = {
    streamcontroller.enable = mkOption {
      description = "Install StreamController (Stream Deck app) with its udev rules";
      type = types.bool;
      default = false;
    };
  };

  config = mkIf config.my-config.streamcontroller.enable {
    # The NixOS module installs the package and the udev rules that give the
    # logged-in user access to the deck; the bare package alone does not.
    programs.streamcontroller.enable = true;

    # Run it headless (-b) for the lifetime of the graphical session; the
    # window is opened on demand from the launcher.
    home-manager.users.wrbbz.systemd.user.services.streamcontroller = {
      Unit = {
        Description = "StreamController (Stream Deck daemon)";
        PartOf = [ "graphical-session.target" ];
        After = [ "graphical-session.target" ];
      };
      Service = {
        ExecStart = "${config.programs.streamcontroller.package}/bin/streamcontroller -b";
        Restart = "on-failure";
        RestartSec = 3;
      };
      Install.WantedBy = [ "graphical-session.target" ];
    };
  };
}
