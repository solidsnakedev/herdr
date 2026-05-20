{
  description = "herdr — agent multiplexer that lives in your terminal";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

    # ghostty supplies libghostty-vt, which herdr links against.
    # Pinned to match vendor/libghostty-vt.vendor.json#source_commit.
    ghostty.url = "github:ghostty-org/ghostty/063ac3ecc5adae6360ae2044dc54e7a68c64f3a1";
  };

  outputs = { self, nixpkgs, ghostty }:
    let
      systems = [ "x86_64-linux" "aarch64-linux" "x86_64-darwin" "aarch64-darwin" ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f system);
    in
    {
      packages = forAllSystems (system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          libghostty-vt = ghostty.packages.${system}.libghostty-vt;
        in
        {
          default = pkgs.rustPlatform.buildRustPackage {
            pname = "herdr";
            version = (builtins.fromTOML (builtins.readFile ./Cargo.toml)).package.version;

            src = self;

            cargoLock = {
              lockFile = ./Cargo.lock;
            };

            HERDR_LIBGHOSTTY_VT_LIB_DIR = "${libghostty-vt}/lib";
            HERDR_LIBGHOSTTY_VT_LINK = "dylib";

            doCheck = false;

            meta = {
              description = "Agent multiplexer that lives in your terminal";
              homepage = "https://herdr.dev";
              license = pkgs.lib.licenses.agpl3Only;
              mainProgram = "herdr";
              platforms = pkgs.lib.platforms.unix;
            };
          };
        });

      devShells = forAllSystems (system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          libghostty-vt = ghostty.packages.${system}.libghostty-vt;
        in
        {
          # `nix develop` mirrors what `just ci` needs. Env vars route cargo
          # to the prebuilt libghostty-vt so zig isn't required for normal dev.
          default = pkgs.mkShell {
            packages = [
              pkgs.rustc
              pkgs.cargo
              pkgs.clippy
              pkgs.rustfmt
              pkgs.cargo-nextest
              pkgs.just
              pkgs.python3
            ];

            HERDR_LIBGHOSTTY_VT_LIB_DIR = "${libghostty-vt}/lib";
            HERDR_LIBGHOSTTY_VT_LINK = "dylib";
          };
        });
    };
}
