{ pkgs, lib, ... }:

# Chatwoot CLI: the declarative equivalent of
#
#     curl -fsSL https://chwt.app/install-cli | sh
#
# That installer downloads `chatwoot_<ver>_<os>_<arch>.tar.gz` from the
# chatwoot/cli GitHub release into ~/.local/bin and then offers to append a
# completion line and a `cw` alias to the shell rc files. Do NOT run it here:
# ~/.local/bin sits ABOVE the Nix profile on PATH (see "PATH precedence" in
# README.md), so its copy would silently shadow this one, and the rc files are
# home-manager store symlinks the appends cannot land in. This module installs
# the same official prebuilt release binary, hash-pinned per system.
#
# Not in nixpkgs on the 26.05 train. The Linux assets are statically linked Go
# binaries, so they run unpatched on any distro/WSL.
#
# Runtime state stays unmanaged: ~/.chatwoot/config.yaml is written by
# `chatwoot auth login`, and the API key lives in the OS keyring.
#
# Version bump: change `version`, then read the four digests out of the
# release's own checksum file - no download needed:
#   curl -sL https://github.com/chatwoot/cli/releases/download/v<VER>/checksums.txt
#   nix hash convert --hash-algo sha256 --to sri <hex>

let
  version = "0.7.0";

  sources = {
    "aarch64-darwin" = { asset = "Darwin_arm64"; hash = "sha256-9TEyJyRDKbWdrMzJP5u/rDIkMksqRV1TuTdFI4xV2E8="; };
    "x86_64-darwin"  = { asset = "Darwin_x86_64"; hash = "sha256-WIWL2MHND+MgqWgEn9h9V8KL4DgIBiQ+gviVQX577yE="; };
    "aarch64-linux"  = { asset = "Linux_arm64"; hash = "sha256-3dsvywd7ryLOtXJnWZ7ZbXAt7RTBMI00nGsV5N/vnZI="; };
    "x86_64-linux"   = { asset = "Linux_x86_64"; hash = "sha256-zQ6WqGmfNjjoCqJgnADdTYlHFAXjrhgjUa0kBpUfIFM="; };
  };
  source = sources.${pkgs.stdenv.hostPlatform.system};

  chatwoot = pkgs.stdenv.mkDerivation {
    pname = "chatwoot";
    inherit version;

    src = pkgs.fetchurl {
      url = "https://github.com/chatwoot/cli/releases/download/v${version}/chatwoot_${version}_${source.asset}.tar.gz";
      inherit (source) hash;
    };

    # `chatwoot` binary (plus LICENSE and README.md) at the archive root.
    sourceRoot = ".";
    dontConfigure = true;
    dontBuild = true;
    # Release binaries are adhoc/linker-signed; stripping on Darwin breaks the
    # signature and the binary refuses to launch.
    dontFixup = true;

    installPhase = ''
      runHook preInstall
      install -Dm755 chatwoot "$out/bin/chatwoot"
      runHook postInstall
    '';

    meta = {
      description = "Chatwoot CLI (conversations, replies and workflows from the terminal)";
      homepage = "https://github.com/chatwoot/cli";
      license = lib.licenses.mit;
      mainProgram = "chatwoot";
      platforms = builtins.attrNames sources;
    };
  };
in
{
  home.packages = [ chatwoot ];
}
