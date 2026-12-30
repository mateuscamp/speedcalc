{
  description = "speedcalc — Blood v0.0.26 development environment";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
  };

  outputs = { self, nixpkgs }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      fallbackPath = pkgs.lib.makeBinPath [ pkgs.clang pkgs.lld pkgs.git ];

      blood = pkgs.stdenvNoCC.mkDerivation {
        pname = "blood";
        version = "0.0.26";

        src = pkgs.fetchurl {
          url = "https://github.com/anomalyco/blood/releases/download/v0.0.26/blood-0.0.26-linux-x86_64.tar.gz";
          sha256 = "48d8559540831112ae35d5699db990eec5176566eee8e3ac29505fd34e62c1e6";
        };

        dontUnpack = true;
        dontBuild = true;
        dontStrip = true;
        dontPatchELF = true;
        dontFixup = true;

        installPhase = ''
          mkdir -p "$out/libexec/blood" "$out/bin"
          tar -xzf "$src" -C "$out/libexec/blood" --no-same-owner

          for prog in blood blood-dev; do
            if [ -f "$out/libexec/blood/$prog" ]; then
              chmod 0555 "$out/libexec/blood/$prog"
              cat > "$out/bin/$prog" <<EOF
          #!${pkgs.runtimeShell}
          export BLOOD_CC="\''${BLOOD_CC:-${pkgs.clang}/bin/clang}"
          export BLOOD_GIT="\''${BLOOD_GIT:-${pkgs.git}/bin/git}"
          export BLOOD_TOOLCHAIN="\''${BLOOD_TOOLCHAIN:-local}"
          export PATH="\''${PATH:+\$PATH:}${fallbackPath}"
          exec "$out/libexec/blood/$prog" "\$@"
          EOF
              chmod 0555 "$out/bin/$prog"
            fi
          done
        '';
      };
    in
    {
      packages.${system} = {
        inherit blood;
        default = blood;
      };

      devShells.${system}.default = pkgs.mkShellNoCC {
        packages = [
          blood
          pkgs.clang
          pkgs.lld
        ];
      };
    };
}
