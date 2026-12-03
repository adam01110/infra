{inputs, ...}: {
  # Held at one revision, since the substitutions below target its class names.
  flake-file.inputs.discord-iconpacks = {
    url = "github:mudrhiod/discord-iconpacks?rev=6e32a7678531d1be32bb59aa1b6d282f6fb73e8a";
    flake = false;
    group = "programs";
  };

  perSystem = {pkgs, ...}: let
    inherit (pkgs) runCommand;
  in {
    # Solar icon pack with classes renamed to Discord's Nov 2026 hash format.
    packages.discord-solar-icons =
      runCommand "solar.css" {
        src = "${inputs.discord-iconpacks}/vencord/solar/solar.css";
      } ''
        substitute $src $out \
          --replace-fail "buttonWrapper__24af7" "buttonWrapper_hfM7yP" \
          --replace-fail "button__67645" "button_Y-8oZW" \
          --replace-fail "button__74017" "button_2x8-Qn" \
          --replace-fail "buttons__74017" "buttons_2x8-Qn" \
          --replace-fail "container__37e49" "container_g6VwXp" \
          --replace-fail "icon_c1e9c4" "icon_M3qk4j" \
          --replace-fail "icon_caf372" "icon_xyJHva" \
          --replace-fail "spriteContainer__04eed" "spriteContainer_SjG8Ug" \
          --replace-fail "sprite__04eed" "sprite_SjG8Ug" \
          --replace-fail "stickerButton__74017" "stickerButton_2x8-Qn" \
          --replace-fail "winButton_c38106" "winButton_3zSH5d"
      '';
  };
}
