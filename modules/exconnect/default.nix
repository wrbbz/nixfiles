# Options only. The part that pulls in the exconnect flake lives in ./config.nix
# and is added by flake.nix just for hosts with `exconnect.enable = true` in
# hosts/<host>/default.nix, so other hosts never touch the (VPN-only) input.
{ lib, ... }:
let inherit (lib) types mkOption;
in {
  options.my-config.exconnect = {
    enable = mkOption {
      description = "Enable exconnect (CLI + system daemon)";
      type = types.bool;
      default = false;
    };
    gui.enable = mkOption {
      description = "Install exconnect GUI (tray app and Dashboard)";
      type = types.bool;
      default = false;
    };
    service.enable = mkOption {
      description = "Run `exconnect up` as a systemd user service (run `exconnect login` once first)";
      type = types.bool;
      default = false;
    };
    qutebrowser.enable = mkOption {
      description = "Route work sites in qutebrowser through exconnect";
      type = types.bool;
      default = false;
    };
  };
}
