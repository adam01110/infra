{inputs, ...}: {
  flake-file.inputs.bedrock-on-linux = {
    url = "github:Wyze3306/BedrockOnLinux";
    tag = "v{version}";
    group = "programs";
  };

  flake.aspects.bedrock-on-linux.homeManager = {pkgs, ...}: let
    inherit (pkgs.stdenv.hostPlatform) system;
  in {
    home.packages = [inputs.bedrock-on-linux.packages.${system}.default];
  };
}
