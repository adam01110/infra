{
  # Carries the crowdsec-blocklist-import package and module until the PR merges; tack drops it then.
  # uptrail: github:NixOS/nixpkgs#486054 until=merged
  flake-file.inputs.nixpkgs.patches = ["https://github.com/NixOS/nixpkgs/pull/486054"];

  # The PR's installPhase copies only the script, so the Python metadata check finds no .dist-info.
  # Install the wheel instead; its entry point has the same name.
  # uptrail: github:NixOS/nixpkgs#486054 until=merged
  flake.overlays.crowdsec-blocklist-import = _final: prev: {
    crowdsec-blocklist-import = prev.crowdsec-blocklist-import.overrideAttrs {
      installPhase = null;
      postInstall = ''
        install -Dm644 grafana-dashboard.json $out/share/grafana/dashboards/crowdsec-blocklist-import.json
      '';
    };
  };
}
