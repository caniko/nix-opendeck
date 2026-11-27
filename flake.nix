{
  description = "OpenDeck package and Home Manager module for Nix";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-parts.url = "github:hercules-ci/flake-parts/ea2630b7470978622c7689a1ff75d2b389175399";
    treefmt-nix = {
      url = "github:numtide/treefmt-nix/a0a97e31a897a3537eea5c49df4f8adaa83b3b37";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    harbor.url = "git+https://github.com/caniko/harbor.git?ref=feat/harbor-monorepo-components&rev=e39fec7d8882fb2b87943ebcc3376767cdcb5f8a&submodules=1";
    # Supplies the legacy activator's writable file declarations.
    home-manager = {
      url = "github:caniko/home-manager/4c9cc3abb2f0d4786fe4edf32198e7ae219502bc";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    obs-opendeck-src = {
      url = "github:PenguinzTech/obs-opendeck/5c729e12254cc67b7847475ae4613cacaa5d153e";
      flake = false;
    };
  };

  outputs = inputs @ {
    self,
    nixpkgs,
    flake-parts,
    treefmt-nix,
    harbor,
    home-manager,
    obs-opendeck-src,
    ...
  }:
    flake-parts.lib.mkFlake {inherit inputs;} {
      systems = ["x86_64-linux"];
      imports = [treefmt-nix.flakeModule];

      flake = {
        overlays.default = final: _:
          nixpkgs.lib.optionalAttrs (final.stdenv.hostPlatform.system == "x86_64-linux") {
            opendeck = final.callPackage ./pkgs/opendeck {};
          };
        homeManagerModules = rec {
          default = opendeck;
          opendeck = import ./modules/home-manager/opendeck.nix {inherit (self.packages.x86_64-linux) opendeck;};
        };
      };

      perSystem = {
        config,
        pkgs,
        system,
        ...
      }: let
        package = (self.overlays.default pkgs pkgs).opendeck;
        privatePkgs = import nixpkgs {
          inherit system;
          config.allowUnfreePredicate = candidate: nixpkgs.lib.getName candidate == "obs-opendeck";
        };
      in {
        treefmt = import ./nix/treefmt.nix {inherit harbor;};
        packages = {
          default = package;
          opendeck = package;
        };
        # No upstream license grant. Never add this to public build or cache jobs.
        legacyPackages.obs-opendeck = privatePkgs.callPackage ./pkgs/obs-opendeck {src = obs-opendeck-src;};
        checks = {
          formatting = config.treefmt.build.check self;
          opendeck = package;
          opendeck-contract = import ./tests/contract.nix {
            inherit pkgs home-manager package;
            module = self.homeManagerModules.default;
          };
        };
      };
    };
}
