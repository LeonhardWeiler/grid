{
  description = "grid - Go realtime canvas";
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };
  outputs = { self, nixpkgs, flake-utils }:
    flake-utils.lib.eachDefaultSystem (system:
      let
        pkgs = import nixpkgs { inherit system; };
        go = pkgs.go_1_27.overrideAttrs (o: rec {
          version = "1.27.4";
          src = pkgs.fetchurl {
            url = "https://go.dev/dl/go${version}.src.tar.gz";
            hash = "sha256-c8+4VxrsDAEXdofbhxY9Rqog6XeWcncokaoXZU2aYJk=";
          };
        });
        buildGoModule = pkgs.buildGoModule.override { inherit go; };
        frontend = pkgs.buildNpmPackage {
          pname = "grid-frontend";
          version = "0.1.0";
          src = ./.;
          nodejs = pkgs.nodejs_24;
          npmDepsHash = "sha256-imqPsnwrXJ9FZ/gyKTy5xrFTuqXGb8HIS50hAEpyuYc=";
          preBuild = "npm test && npm exec tsc -- --noEmit";
          installPhase = "cp -r public/dist $out";
        };
      in {
		packages.frontend = frontend;
        packages.default = buildGoModule {
          pname = "grid";
          version = "0.1.0";
          src = ./.;
          vendorHash = "sha256-1ckWAhiyEgGgIk/9Y/bgj4msc4eNVpsRgyIpxK8hDks=";
          ldflags = [ "-s" "-w" "-X grid/internal.Revision=${self.rev or self.dirtyRev or "dev"}" ];
          preCheck = ''
            test -z "$(gofmt -l main.go internal)"
            go vet ./...
          '';
          checkFlags = [ "-race" ];
          postInstall = ''
            mkdir -p $out/share
            ln -s ${frontend} $out/share/grid
          '';
        };
        devShells.default = pkgs.mkShell {
          packages = with pkgs; [ go gopls gotools air git nodejs_24 chromium gitleaks ];
          BROWSER_EXECUTABLE = "${pkgs.chromium}/bin/chromium";
        };
      });
}
