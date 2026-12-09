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
  };
}
