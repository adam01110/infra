{inputs, ...}: {
  flake-file.inputs.vencord-snippets = {
    url = "github:yiruzu/vencord-snippets";
    flake = false;
    group = "programs";
  };

  perSystem = {pkgs, ...}: let
    inherit (pkgs) runCommand;
  in {
    # Already uses Discord's current class format, so no substitutions are needed.
    packages.discord-bubble-usernames = runCommand "bubbleUsernames.css" {} ''
      cp ${inputs.vencord-snippets}/snippets/BubbleUsernames/import.css $out
    '';
  };
}
