{
  description = "flake for glide-browser";
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/master";

  outputs =
    {
      self,
      nixpkgs,
    }:
    let
      allSystems = [
        "x86_64-linux" # 64-bit Intel/AMD Linux
        "aarch64-linux" # 64-bit ARM Linux
        "x86_64-darwin" # 64-bit Intel macOS
        "aarch64-darwin" # 64-bit ARM macOS
      ];
      forAllSystems =
        f:
        nixpkgs.lib.genAttrs allSystems (
          system:
          f {
            inherit system;
            pkgs = import nixpkgs {
              inherit system;
              config.allowUnfree = true;
            };
          }
        );
    in
    {
      packages = forAllSystems (
        {
          system,
          pkgs,
          ...
        }:
        let
          glide-browser = pkgs.stdenv.mkDerivation rec {
            pname = "glide-browser";
            version = "0.1.62a";

            src =
              let
                sources = {
                  "x86_64-linux" = pkgs.fetchurl {
                    url = "https://github.com/glide-browser/glide/releases/download/${version}/glide.linux-x86_64.tar.xz";
                    sha256 = "1iaq84cyji6jb9pbj6hjm23maaybvjv4v9nqadsbdjvrdf658v3b";
                  };
                  "aarch64-linux" = pkgs.fetchurl {
                    url = "https://github.com/glide-browser/glide/releases/download/${version}/glide.linux-aarch64.tar.xz";
                    sha256 = "1kdyjknil61fahxgky5sa2lrnmxpbyf2kn9vqjzjg2gixdnl6kng";
                  };
                  "x86_64-darwin" = pkgs.fetchurl {
                    url = "https://github.com/glide-browser/glide/releases/download/${version}/glide.macos-x86_64.dmg";
                    sha256 = "1f07d7jddddq0rgjhz1i6kbiv4njbpmybplkl71c6l9mnwfjlkh3";
                  };
                  "aarch64-darwin" = pkgs.fetchurl {
                    url = "https://github.com/glide-browser/glide/releases/download/${version}/glide.macos-aarch64.dmg";
                    sha256 = "1iaq84cyji6jb9pbj6hjm23maaybvjv4v9nqadsbdjvrdf658v3b";
                  };
                };
              in
              sources.${system};

            # patch stoled from https://git.pyrox.dev/pyrox/nix/src/branch/main/packages/glide-browser-bin/package.nix

            nativeBuildInputs =
              with pkgs;
              [
                autoPatchelfHook
                patchelfUnstable
                wrapGAppsHook3
              ]
              ++ pkgs.lib.optionals pkgs.stdenv.isDarwin [ pkgs.undmg ];

            buildInputs =
              with pkgs;
              pkgs.lib.optionals pkgs.stdenv.isLinux [
                alsa-lib
                dbus-glib
                gtk3
                xorg.libXtst
              ];

            runtimeDependencies =
              with pkgs;
              pkgs.lib.optionals pkgs.stdenv.isLinux [
                curl
                libva
                pciutils
              ];

            appendRunpaths = pkgs.lib.optionals pkgs.stdenv.isLinux [ "${pkgs.pipewire}/lib" ];

            patchelfFlags = [ "--no-clobber-old-sections" ];

            sourceRoot = ".";

            installPhase =
              if pkgs.stdenv.isLinux then
                ''
                  runHook preInstall

                  mkdir -p $out/bin $out/lib/glide
                  cp -r glide/* $out/lib/glide/
                  chmod +x $out/lib/glide/glide

                  runHook postInstall
                ''
              else
                ''
                  mkdir -p $out/Applications
                  cp -r Glide.app $out/Applications/
                '';

            postInstall = pkgs.lib.optionalString pkgs.stdenv.isLinux ''
              ln -s $out/lib/glide/glide $out/bin/glide
              ln -s $out/bin/glide $out/bin/glide-browser
            '';

            meta = {
              description = "Glide Browser";
              homepage = "https://github.com/glide-browser/glide";
              platforms = [
                "x86_64-linux"
                "aarch64-linux"
                "x86_64-darwin"
                "aarch64-darwin"
              ];
            };
          };
        in
        {
          inherit glide-browser;
          default = glide-browser;
        }
      );
    };
}
