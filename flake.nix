{
  description = "DM - Download manager";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    systems.url = "github:nix-systems/default";
  };

  outputs =
    {
      self,
      nixpkgs,
      systems,
      ...
    }:
    let
      forEachSystem =
        f: nixpkgs.lib.genAttrs (import systems) (system: f nixpkgs.legacyPackages.${system});
    in
    {
      devShells = forEachSystem (pkgs: {
        default = pkgs.mkShell {
          packages = [
            pkgs.go
            pkgs.golangci-lint
          ];
        };
      });

      checks = forEachSystem (pkgs: {
        go =
          pkgs.runCommand "dm-go-checks"
            {
              nativeBuildInputs = [
                pkgs.go
                pkgs.golangci-lint
              ];
            }
            ''
              export HOME="$TMPDIR"
              cp -R ${self} project
              chmod -R u+w project
              cd project

              gofmt -l . > "$TMPDIR/unformatted"
              if test -s "$TMPDIR/unformatted"; then
                cat "$TMPDIR/unformatted"
                exit 1
              fi

              if test -n "$(find . -name '*.go' -not -path './vendor/*' -print -quit)"; then
                go vet ./...
                golangci-lint run
                go test ./...
              fi
              touch "$out"
            '';
      });
    };
}
