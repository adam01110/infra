{
  # keep-sorted start
  inputs,
  self,
  # keep-sorted end
  ...
}: {
  flake-file.inputs.determinate = {
    url = "https://flakehub.com/f/DeterminateSystems/determinate/3.tar.gz";
    group = "system";
    excludeFollow = ["nixpkgs"];
  };

  # Tools carrying upstream Nix warn about Determinate-only settings in nix.conf.
  flake.overlays.determinate = _final: prev: let
    inherit (prev.stdenv.hostPlatform) system;

    nixPackages = inputs.determinate.inputs.nix.packages.${system};

    # nixd links against the Nix libraries instead of running the CLI.
    withDeterminateLibs = package:
      package.override {
        nixVersions.latest.libs = nixPackages;
      };
  in {
    nix = nixPackages.default;

    # keep-sorted start block=yes newline_separated=yes
    nixd = (withDeterminateLibs prev.nixd).overrideAttrs (oldAttrs: {
      # Determinate's Value::type has no template parameter and always treats
      # uninitialized values as thunks, which is what `<true>` asks for upstream.
      postPatch =
        (oldAttrs.postPatch or "")
        + ''
          substituteInPlace lib/Eval/AttrSetProvider.cpp \
            --replace-fail 'V.type<true>()' 'V.type()'
        '';
    });

    nixf = withDeterminateLibs prev.nixf;

    nixt = withDeterminateLibs prev.nixt;
    # keep-sorted end
  };

  flake.modules.generic.determinate = {pkgs, ...}: {
    nixpkgs.overlays = [self.overlays.determinate];

    nix.package = pkgs.nix;

    nix.settings = let
      cache = "https://install.determinate.systems";
    in {
      substituters = [cache];
      trusted-substituters = [cache];
      trusted-public-keys = ["cache.flakehub.com-3:hJuILl5sVK4iKm86JzgdXW12Y2Hwd5G07qKtHTOcDCM="];
    };
  };
}
