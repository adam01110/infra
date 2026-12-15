{self, ...}: {
  flake.aspects.gitfetch.homeManager = {
    # keep-sorted start
    config,
    lib,
    osConfig,
    pkgs,
    # keep-sorted end
    ...
  }: let
    inherit (lib) getExe;
    inherit (pkgs) writeShellApplication;

    hostname = osConfig.networking.hostName;
    tokenSecret = "github/${hostname}/gitfetch_token";

    gitfetchWrapper = writeShellApplication {
      name = "gitfetch";
      runtimeInputs = [pkgs.gh];
      text = ''
        GH_TOKEN="$(cat "${config.sops.secrets.${tokenSecret}.path}")"
        export GH_TOKEN
        exec "${getExe pkgs.gitfetch}" "$@"
      '';
    };
  in {
    sops.secrets.${tokenSecret}.sopsFile = "${self}/secrets/github.yaml";

    home.packages = [gitfetchWrapper];
    home.shellAbbreviations.gf = "gitfetch";
  };
}
