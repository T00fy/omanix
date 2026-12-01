{
  config,
  pkgs,
  lib,
  ...
}:
let
  cfg = config.omanix.languages;

  terraformAlias = pkgs.writeShellScriptBin "terraform" ''
    exec ${pkgs.opentofu}/bin/tofu "$@"
  '';

  # hadolint's deps (language-docker, spdx) have version bounds that exclude
  # the time / Cabal-syntax shipped with GHC 9.12; jailbreak them until nixpkgs
  # fixes it upstream. Remove once `pkgs.hadolint` builds on its own again.
  hadolint =
    let
      hl = pkgs.haskell.lib.compose;
      hp = pkgs.haskellPackages.override {
        overrides = _: super: {
          language-docker = hl.doJailbreak super.language-docker;
          spdx = hl.doJailbreak super.spdx;
        };
      };
    in
    hl.justStaticExecutables hp.hadolint;
in
{
  options.omanix.languages = {
    nix.enable = lib.mkEnableOption "Nix development tools" // {
      default = true;
    };
    markdown.enable = lib.mkEnableOption "Markdown tools" // {
      default = true;
    };
    rust.enable = lib.mkEnableOption "Rust toolchain";
    go.enable = lib.mkEnableOption "Go toolchain";
    java.enable = lib.mkEnableOption "Java toolchain";
    docker.enable = lib.mkEnableOption "Docker tools";
    terraform.enable = lib.mkEnableOption "Terraform toolchain";
    typescript.enable = lib.mkEnableOption "TypeScript/JavaScript toolchain";
    tailwind.enable = lib.mkEnableOption "Tailwind CSS tools";
    json.enable = lib.mkEnableOption "JSON tools";
    dart.enable = lib.mkEnableOption "Dart/Flutter toolchain";
    dotnet.enable = lib.mkEnableOption "dotnet toolchain";
  };

  config = {
    home.packages =
      with pkgs;
      lib.flatten [
        (lib.optionals cfg.nix.enable [
          nixd
          nixfmt
          statix
          deadnix
        ])

        (lib.optionals cfg.markdown.enable [
          marksman
          markdownlint-cli2
        ])

        (lib.optionals cfg.rust.enable [
          rustc
          cargo
          rust-analyzer
          rustfmt
          clippy
        ])

        (lib.optionals cfg.go.enable [
          go
          gopls
          golangci-lint
          delve
          gomodifytags
          impl
          gotests
        ])

        (lib.optionals cfg.java.enable [
          jdk
          jdt-language-server
          maven
          gradle
        ])

        (lib.optionals cfg.docker.enable [
          dockerfile-language-server
          docker-compose-language-service
          hadolint # jailbroken local binding, see let-block
        ])

        (lib.optionals cfg.terraform.enable [
          opentofu
          terraformAlias
          terraform-ls
          tflint
        ])

        (lib.optionals cfg.typescript.enable [
          nodejs
          typescript
          typescript-language-server
          prettier
          vscode-langservers-extracted
          emmet-language-server
        ])

        (lib.optionals cfg.tailwind.enable [
          tailwindcss-language-server
        ])

        (lib.optionals (cfg.json.enable && !cfg.typescript.enable) [
          vscode-langservers-extracted
        ])

        (lib.optionals cfg.dart.enable [
          flutter
        ])

        (lib.optionals cfg.dotnet.enable [
          (dotnetCorePackages.combinePackages [
            dotnetCorePackages.sdk_10_0
          ])
          roslyn-ls
          netcoredbg
          csharpier
        ])
      ];
  };
}
