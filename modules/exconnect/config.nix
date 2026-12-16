# Imported by flake.nix only when my-config.exconnect.enable is set for the host.
#
# The input is fetched over the `exit` SSH alias (~/.ssh/config.d/git, outside
# this repo), so the GitLab domain never appears in flake.nix or flake.lock.
# Eval as root (e.g. `doas nixos-rebuild`) has no such alias and usually
# no VPN either: it relies on the locked source already being in the store.
# extraDependencies keeps it (and exconnect's own inputs) alive across GC.
{ config, inputs, ... }:
let cfg = config.my-config.exconnect;
in {
  imports = [ inputs.exconnect.nixosModules.default ];

  system.extraDependencies = [
    inputs.exconnect.outPath
    inputs.exconnect.inputs.nixpkgs.outPath
    inputs.exconnect.inputs.rust-overlay.outPath
  ];

  home-manager.users.wrbbz = {
    imports = [ inputs.exconnect.homeManagerModules.default ];
    services.exconnect = {
      enable = true;
      gui.enable = cfg.gui.enable;
      service.enable = cfg.service.enable;
      qutebrowser.enable = cfg.qutebrowser.enable;
    };
  };
}
