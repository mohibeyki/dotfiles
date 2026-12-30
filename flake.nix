{
  description = "Mohi's nix config flake";

  inputs = {
    # nixos-unstable is the channel Hydra publishes to cache.nixos.org.
    # nixpkgs-unstable is not, so a NixOS rebuild compiles the system.
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    nix-flatpak.url = "github:gmodena/nix-flatpak";

    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.follows = "nixpkgs";
    };

    nix-darwin = {
      url = "github:nix-darwin/nix-darwin/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    hyprland = {
      url = "github:hyprwm/Hyprland";
    };

    rose-pine-hyprcursor = {
      url = "github:ndom91/rose-pine-hyprcursor";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    llm-agents.url = "github:numtide/llm-agents.nix";

    dux = {
      url = "github:duxlabs-dev/dux-shell/stable";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    dgop = {
      url = "github:duxlabs-dev/dux-gop";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    dux-plugin-registry = {
      url = "github:duxlabs-dev/dux-plugin-registry";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    neovim-nightly-overlay = {
      url = "github:nix-community/neovim-nightly-overlay";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    strata = {
      url = "github:Niko1221/Strata/v0.2.46";
      flake = false;
    };

    nix-homebrew.url = "github:zhaofengli/nix-homebrew";

    homebrew-core = {
      url = "github:homebrew/homebrew-core";
      flake = false;
    };

    homebrew-cask = {
      url = "github:homebrew/homebrew-cask";
      flake = false;
    };

    lanzaboote = {
      url = "github:nix-community/lanzaboote";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    inputs:
    let
      overlays = [
        inputs.neovim-nightly-overlay.overlays.default
      ];
    in
    inputs.flake-parts.lib.mkFlake { inherit inputs; } (
      { config, lib, ... }:
      {
        flake = {
          nixosConfigurations.sauron = inputs.nixpkgs.lib.nixosSystem {
            system = "x86_64-linux";
            specialArgs = { inherit inputs overlays; };
            modules = [ ./nixos-configurations/sauron/default.nix ];
          };

          darwinConfigurations.legolas = inputs.nix-darwin.lib.darwinSystem {
            specialArgs = { inherit inputs overlays; };
            modules = [ ./darwin-configurations/legolas/default.nix ];
          };
        };

        systems = [
          "x86_64-linux"
          "aarch64-darwin"
        ];

        perSystem =
          { pkgs, system, ... }:
          let
            treefmt = pkgs.treefmt.withConfig {
              runtimeInputs = [
                pkgs.nixfmt
                pkgs.stylua
              ];
              settings.formatter = {
                nixfmt = {
                  command = "nixfmt";
                  includes = [ "*.nix" ];
                };
                stylua = {
                  command = "stylua";
                  options = [
                    "--config-path"
                    "${./.stylua.toml}"
                  ];
                  includes = [ "*.lua" ];
                };
              };
            };
          in
          {
            formatter = treefmt;

            devShells = rec {
              nix = pkgs.mkShell {
                packages = with pkgs; [
                  nixd
                  nixfmt
                  statix
                ];
              };
              lua = pkgs.mkShell {
                packages = with pkgs; [
                  lua-language-server
                  stylua
                ];
              };
              python = pkgs.mkShell {
                packages = with pkgs; [
                  python3
                  pyright
                  ruff
                  uv
                ];
              };
              web = pkgs.mkShell {
                packages = with pkgs; [
                  nodejs
                  vscode-langservers-extracted
                  yaml-language-server
                ];
              };
              writing = pkgs.mkShell {
                packages = with pkgs; [
                  taplo
                ];
              };
              # Tools used while working in this repository.
              default = pkgs.mkShell {
                inputsFrom = [
                  nix
                  lua
                  writing
                ];
              };
            };

            # Eval-only: does not build the host. Realizes a drvPath string so
            # `nix flake check` on this system actually type-checks the matching
            # host (legolas on Darwin, sauron on Linux).
            checks = {
              format = pkgs.runCommand "format-check" { nativeBuildInputs = [ treefmt ]; } ''
                treefmt --ci --no-cache --tree-root ${./.}
                touch $out
              '';
            }
            // lib.optionalAttrs (system == "aarch64-darwin") {
              host-eval = pkgs.runCommand "legolas-eval" { } ''
                echo ${builtins.unsafeDiscardStringContext config.flake.darwinConfigurations.legolas.system.drvPath} > $out
              '';
            }
            // lib.optionalAttrs (system == "x86_64-linux") {
              host-eval = pkgs.runCommand "sauron-eval" { } ''
                echo ${builtins.unsafeDiscardStringContext config.flake.nixosConfigurations.sauron.config.system.build.toplevel.drvPath} > $out
              '';
            };
          };
      }
    );
}
