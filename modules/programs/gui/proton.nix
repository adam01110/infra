{
  flake.aspects.proton.homeManager = {pkgs, ...}: {
    home.packages = [
      # The Python project is named proton-vpn-gtk-app, so the pname check fails.
      # uptrail: github:NixOS/nixpkgs#607213
      (pkgs.proton-vpn.overridePythonAttrs {dontCheckPythonMetadata = true;})
    ];
  };
}
