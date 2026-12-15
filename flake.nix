{
  description = "Personal Nix packages";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      system = "x86_64-linux";
      inherit (nixpkgs) lib;
      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfree = true;
      };

      # every directory in pkgs/ containing a package.nix becomes a package
      names = builtins.attrNames (
        lib.filterAttrs (n: t: t == "directory" && builtins.pathExists ./pkgs/${n}/package.nix) (
          builtins.readDir ./pkgs
        )
      );
      call = p: lib.genAttrs names (n: p.callPackage ./pkgs/${n}/package.nix { });

      # packages that ship an update.sh get an `update-<name>` app
      withUpdater = lib.filter (n: builtins.pathExists ./pkgs/${n}/update.sh) names;
    in
    {
      overlays.default = final: _prev: call final;

      packages.${system} = call pkgs;

      # nix run .#update-<name>
      apps.${system} = lib.listToAttrs (
        map (
          n:
          lib.nameValuePair "update-${n}" {
            type = "app";
            program = lib.getExe (
              pkgs.writeShellApplication {
                name = "update-${n}";
                runtimeInputs = with pkgs; [
                  curl
                  jq
                  gnutar
                  gzip
                  gnused
                  coreutils
                  diffutils
                  git
                ];
                # update scripts run inside their package directory
                text = ''
                  cd "$(git rev-parse --show-toplevel)/pkgs/${n}"
                  ${builtins.readFile ./pkgs/${n}/update.sh}
                '';
              }
            );
          }
        ) withUpdater
      );

      formatter.${system} = pkgs.nixfmt-rfc-style;
    };
}
