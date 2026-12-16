{
  description = "wrbbz's personal NixOS setup";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

    nix-darwin = {
      url = "github:lnl7/nix-darwin/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixos-hardware.url = "github:NixOS/nixos-hardware/master";

    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-homebrew.url = "github:zhaofengli-wip/nix-homebrew";
    homebrew-bundle = {
      url = "github:homebrew/homebrew-bundle";
      flake = false;
    };
    homebrew-core = {
      url = "github:homebrew/homebrew-core";
      flake = false;
    };
    homebrew-cask = {
      url = "github:homebrew/homebrew-cask";
      flake = false;
    };
    textfox.url = "github:adriankarlen/textfox";
    mac-app-util = {
      url = "github:hraban/mac-app-util";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    sidra.url = "github:wimpysworld/sidra";

    nixflix = {
      url = "github:kiriwalawren/nixflix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    do-next = {
      url = "github:ejiektpobehuk/do-next";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    slk = {
      url = "github:gammons/slk";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    humanizer = {
      url = "github:blader/humanizer";
      flake = false;
    };

    humanizer-ru = {
      url = "github:Vladimir-Human/humanizer-ru";
      flake = false;
    };

    rfc-skills = {
      url = "github:lemieux/rfc-skills";
      flake = false;
    };

    # Private, VPN-only. `exit` is an SSH alias (~/.ssh/config.d/git) so the
    # domain stays out of the repo. Only fetched for hosts that enable
    # my-config.exconnect; refresh with `just update-exconnect`.
    exconnect.url = "git+ssh://exit/platform/tailscale/exconnect/exconnect";
  };

  outputs =
    {
      self,
      nixpkgs,
      nix-darwin,
      home-manager,
      nixos-hardware,
      nix-homebrew,
      homebrew-bundle,
      homebrew-core,
      homebrew-cask,
      mac-app-util,
      textfox,
      sops-nix,
      sidra,
      nixflix,
      ...
    }@inputs:
    let
      lib = nixpkgs.lib;

      mkSystem =
        {
          hostName,
          system,
          isDarwin ? false,
        }:
        (
          (
            {
              my-config ? { },
              zfs-root ? null,
              pkgs,
              system,
              ...
            }:
            let
              builder = if isDarwin then nix-darwin.lib.darwinSystem else nixpkgs.lib.nixosSystem;

              hmModule =
                if isDarwin then
                  home-manager.darwinModules.home-manager
                else
                  home-manager.nixosModules.home-manager;

              pkgs = import nixpkgs { inherit system; };

              entryModule =
                { lib, ... }:
                {
                  inherit my-config;

                  # Conditionally include zfs-root only on Linux
                }
                // (if isDarwin then { } else { inherit zfs-root; })
                // {

                  system.configurationRevision =
                    if (self ? rev) then self.rev else throw "refuse to build: git tree is dirty";

                  system.stateVersion = if isDarwin then 6 else "25.11";

                  imports = lib.optionals (!isDarwin) [
                    "${nixpkgs}/nixos/modules/installer/scan/not-detected.nix"
                  ];
                };

              hostSpecific =
                if builtins.pathExists ./hosts/${hostName}/configuration.nix then
                  import ./hosts/${hostName}/configuration.nix (
                    if isDarwin then { inherit pkgs; } else { inherit pkgs nixos-hardware; }
                  )
                else
                  { };

              sharedConfig = import (if isDarwin then ./darwin.nix else ./configuration.nix) { inherit pkgs; };

              modules =
                (lib.optionals isDarwin [ mac-app-util.darwinModules.default ])
                ++ (lib.optionals (!isDarwin) [
                  sops-nix.nixosModules.sops
                  nixflix.nixosModules.default
                ])
                # Read from the host's plain my-config data (not module config),
                # so hosts without exconnect never force the private input.
                ++ (lib.optionals (!isDarwin && (my-config.exconnect.enable or false)) [
                  ./modules/exconnect/config.nix
                ])
                ++ [
                  ./modules
                  (if isDarwin then ./modules/darwin.nix else ./modules/linux.nix)

                  hostSpecific

                  (entryModule { inherit lib; })

                  # Home Manager (unified)
                  hmModule
                  {
                    home-manager.useGlobalPkgs = true;
                    home-manager.useUserPackages = true;
                    home-manager.extraSpecialArgs = { inherit inputs; };
                    home-manager.sharedModules =
                      lib.optionals isDarwin [ mac-app-util.homeManagerModules.default ]
                      ++ [ sops-nix.homeManagerModules.sops ];
                  }

                  # Shared config per-OS
                  sharedConfig
                ]
                # Darwin-only Homebrew config, placed after shared config.
                ++ (lib.optionals isDarwin [
                  nix-homebrew.darwinModules.nix-homebrew
                  {
                    nix-homebrew = {
                      user = "wrbbz";
                      enable = true;
                      taps = {
                        "homebrew/homebrew-core" = homebrew-core;
                        "homebrew/homebrew-cask" = homebrew-cask;
                        "homebrew/homebrew-bundle" = homebrew-bundle;
                      };
                      mutableTaps = false;
                      autoMigrate = true;
                    };
                  }
                ]);
            in
            builder {
              inherit system;
              specialArgs = { inherit inputs isDarwin; };
              modules = modules;
            }
          )
          (
            import ./hosts/${hostName} {
              inherit system;
              pkgs = nixpkgs.legacyPackages.${system};
            }
          )
        );
    in
    {
      nixosConfigurations = {
        wrbbzCool = mkSystem {
          hostName = "wrbbzCool";
          system = "x86_64-linux";
        };
        wrbbzGM = mkSystem {
          hostName = "wrbbzGM";
          system = "x86_64-linux";
        };
        wrbbzLian = mkSystem {
          hostName = "wrbbzLian";
          system = "x86_64-linux";
        };
      };

      darwinConfigurations = {
        wrbbzMBook = mkSystem {
          hostName = "wrbbzMBook";
          system = "aarch64-darwin";
          isDarwin = true;
        };
      };
    };
}
