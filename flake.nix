{
  inputs = {
    crane.url = "github:ipetkov/crane";
    flake-utils.url = "github:numtide/flake-utils";
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    rust-overlay = {
      url = "github:oxalica/rust-overlay";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };
  outputs =
    {
      self,
      crane,
      flake-utils,
      nixpkgs,
      rust-overlay,
    }:
    {
      lib.mk =
        {
          src-dirpath,
          toolchain-filepath ? src-dirpath + "/rust-toolchain.toml",
          get-dev-shell-native-build-inputs ? (_pkgs: [ ]),
          get-extra-crane-lib-build-package-args ? (_pkgs: { }),
        }:
        flake-utils.lib.eachDefaultSystem (
          system:
          let
            rust-toolchain-overlay = import rust-overlay;
            pkgs = import nixpkgs {
              system = system;
              overlays = [ rust-toolchain-overlay ];
            };
            get-rust-toolchain = pkgs: pkgs.rust-bin.fromRustupToolchainFile toolchain-filepath;
            crane-lib = (crane.mkLib pkgs).overrideToolchain get-rust-toolchain;
            default-build-package-args.src = crane-lib.cleanCargoSource src-dirpath;
            extra-build-package-args = get-extra-crane-lib-build-package-args pkgs;
            build-package-args = default-build-package-args // extra-build-package-args;
          in
          {
            packages.default = crane-lib.buildPackage build-package-args;
            devShells.default = crane-lib.devShell {
              nativeBuildInputs = get-dev-shell-native-build-inputs pkgs;
            };
            formatter = pkgs.nixfmt;
          }
        );
    };
}