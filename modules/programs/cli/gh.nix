{self, ...}: {
  flake.aspects.gh.homeManager = {
    # keep-sorted start
    config,
    lib,
    osConfig,
    pkgs,
    vars,
    # keep-sorted end
    ...
  }: let
    inherit (lib) getExe;
    inherit (pkgs) runCommand writeShellApplication;

    inherit (vars) gitUsername;

    hostname = osConfig.networking.hostName;
    tokenSecret = "github/${hostname}/token";

    ghCompletions = runCommand "gh-fish-completions" {} ''
      install -Dm644 ${pkgs.gh}/share/fish/vendor_completions.d/gh.fish $out/share/fish/vendor_completions.d/gh.fish
    '';

    ghWrapper = writeShellApplication {
      name = "gh";
      runtimeInputs = with pkgs; [
        # keep-sorted start
        coreutils
        jujutsu
        # keep-sorted end
      ];
      text = ''
        if [ -z "''${GIT_DIR:-}" ] && git_dir="$(jj git root 2>/dev/null)"; then
          export GIT_DIR="$git_dir"
        fi

        GH_TOKEN="$(cat "${config.sops.secrets.${tokenSecret}.path}")"
        export GH_TOKEN
        exec "${getExe pkgs.gh}" "$@"
      '';
    };
  in {
    sops.secrets.${tokenSecret}.sopsFile = "${self}/secrets/github.yaml";

    home.packages = [ghCompletions];

    programs.gh = {
      enable = true;

      package = ghWrapper;

      hosts."github.com".user = gitUsername;

      settings = {
        # keep-sorted start
        git_protocol = "ssh";
        telemetry = "disabled";
        # keep-sorted end
      };
    };

    home.sessionVariables.GH_TELEMETRY = false;
  };
}
