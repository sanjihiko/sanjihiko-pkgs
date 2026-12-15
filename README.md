# sanjihiko-pkgs - vibecoded, beware!

Personal Nix packages. Binary releases of closed-source apps are repackaged
with `autoPatchelfHook`, and a scheduled GitHub Action keeps them up to date.

## Packages

| Package   | Description                                   | License |
| --------- | --------------------------------------------- | ------- |
| `umoupen` | Drawing and animation app (binary release)    | unfree  |

## Layout

```
pkgs/<name>/package.nix   # callPackage-style derivation (required)
pkgs/<name>/update.sh     # optional; adds `nix run .#update-<name>` and CI updates
pkgs/<name>/version.json  # optional; whatever update.sh maintains
```

The flake discovers every directory under `pkgs/` that has a `package.nix`,
so adding a package does not require editing `flake.nix`.

## Usage

```nix
# flake.nix of your system
inputs.sanjihiko-pkgs = {
  url = "github:sanjihiko/sanjihiko-pkgs";
  inputs.nixpkgs.follows = "nixpkgs";
};

# configuration.nix
environment.systemPackages = [
  inputs.sanjihiko-pkgs.packages.${pkgs.stdenv.hostPlatform.system}.umoupen
];
# or: nixpkgs.overlays = [ inputs.sanjihiko-pkgs.overlays.default ];
```

Unfree packages need `nixpkgs.config.allowUnfree = true` when used through the overlay.

Update with `nix flake update sanjihiko-pkgs`.

## Adding a package

1. Create `pkgs/<name>/package.nix`.
2. If upstream can be polled, add `pkgs/<name>/update.sh` (run from the package
   directory; it must rewrite its files in place and exit 0 when nothing changed).
3. `nix build .#<name>`.

## CI

`.github/workflows/update.yml` runs every 6 hours: for each package with an
`update.sh` it runs the updater, rebuilds, and commits only if the build passes.

Binary caches: do not push closed-source packages to a public cache; their
licenses may not allow redistribution.
