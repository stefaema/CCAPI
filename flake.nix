{
  description = "a client for Canon's Camera Control API";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/e2587caef70cea85dd97d7daab492899902dbf5d";
  };

  outputs = { self, nixpkgs, ... }:
    let
      lib = nixpkgs.lib;
      systems = [ "x86_64-linux" "aarch64-linux" "x86_64-darwin" "aarch64-darwin" ];

      # A python-package-set overlay, so any consumer building its own
      # interpreter can add `ccapi` the same way STEF's rig module adds
      # build123d: compose this into `packageOverrides` before calling
      # `python.withPackages`.
      overlay = final: prev: {
        ccapi = final.buildPythonPackage {
          pname = "ccapi";
          version = "0.1.0";
          pyproject = true;
          src = self;
          build-system = [ final.hatchling ];
          dependencies = [ final.requests ];
        };
      };

      forSystem = system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          python = pkgs.python3.override { packageOverrides = overlay; };
          shellPython = python.withPackages (ps: [ ps.ccapi ps.pytest ]);
        in
        {
          devShell = pkgs.mkShell {
            name = "ccapi";
            buildInputs = [ shellPython pkgs.ruff pkgs.basedpyright ];
            shellHook = ''
              root="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
              export PYTHONPATH="$root''${PYTHONPATH:+:$PYTHONPATH}"
            '';
          };
          package = python.pkgs.ccapi;
        };

      here = lib.genAttrs systems forSystem;
    in
    {
      overlays.default = overlay;
      devShells = lib.mapAttrs (_: v: { default = v.devShell; }) here;
      packages = lib.mapAttrs (_: v: { default = v.package; }) here;
    };
}
