{
  description = "Multi-machine NixOS configuration";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/26.11";
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";
    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    zen-browser = {
      url = "github:youwen5/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    helium-browser = {
      url = "github:schembriaiden/helium-browser-nix-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    whatsup-rs = {
      url = "github:MystiaFin/whatsup-rs/release";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # apps without a ready-made download stay on the versions already built,
    # both nixpkgs revs are pinned so flake updates never compile them
    nixpkgs-built.url = "github:NixOS/nixpkgs/8c50a710ddca43d7a530fb805ad55bde8d0141c5";
    nixpkgs-unstable-built.url = "github:NixOS/nixpkgs/23bf3288d87fd6d46b0f2ef6e7050b770839f5d6";
    spicetify-nix = {
      url = "github:Gerg-L/spicetify-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # yapfast and the nixpkgs it builds with are both pinned to what is already built,
    # so flake updates never recompile it; following nixpkgs-unstable rebuilt it on every bump
    nixpkgs-yapfast.url = "github:NixOS/nixpkgs/d5cc6833999746cffdfe0598f7bc801a57b887a9";
    yapfast = {
      url = "github:yapfast/yapfast/da4058f43350a08288153bb829856ba0f1bb46a9";
      inputs.nixpkgs.follows = "nixpkgs-yapfast";
    };
    pjsk-cursors = {
      url = "github:MystiaFin/pjsk-cursors-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      home-manager,
      ...
    }@inputs:
    let
      system = "x86_64-linux";
      stateVersion = "26.05";
      overlay-unstable = final: _prev: {
        unstable = import inputs.nixpkgs-unstable {
          inherit system;
          config.allowUnfree = true;
        };
      };
      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfree = true;
        overlays = [ overlay-unstable ];
      };
      pkgs-unstable = import inputs.nixpkgs-unstable {
        inherit system;
        config.allowUnfree = true;
      };

      pkgs-built = import inputs.nixpkgs-built {
        inherit system;
        config.allowUnfree = true;
      };
      pkgs-unstable-built = import inputs.nixpkgs-unstable-built {
        inherit system;
        config.allowUnfree = true;
      };

      mkHost =
        hostName:
        nixpkgs.lib.nixosSystem {
          inherit system;
          specialArgs = { inherit inputs stateVersion; };
          modules = [
            ./modules/hosts/${hostName}/default.nix
            ./modules/configurations/default.nix
          ];
        };

      mkHome =
        hostName: hostConfig:
        home-manager.lib.homeManagerConfiguration {
          inherit pkgs;
          extraSpecialArgs = {
            inherit
              inputs
              stateVersion
              hostName
              pkgs-unstable
              pkgs-built
              pkgs-unstable-built
              ;
            isDesktop = hostConfig.config.features.desktop;
            isGaming = hostConfig.config.features.game;
          };
          modules = [
            {
              home = {
                username = "mystiafin";
                homeDirectory = "/home/mystiafin";
                inherit stateVersion;
              };
            }
            ./modules/config
            ./modules/pkgs
            ./modules/hosts/${hostName}/home
          ];
        };

      nixosConfigurations = {
        kanade = mkHost "kanade";
        mafuyu = mkHost "mafuyu";
      };
    in
    {
      inherit nixosConfigurations;
      homeConfigurations = {
        kanade = mkHome "kanade" nixosConfigurations.kanade;
        mafuyu = mkHome "mafuyu" nixosConfigurations.mafuyu;
      };
    };
}
