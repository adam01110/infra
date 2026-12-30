{
  flake.aspects = {aspects, ...}: {
    gaming.includes = with aspects; [
      # keep-sorted start
      bedrock-on-linux
      heroic
      lsfg
      mangohud
      optiscaler
      prism
      sober
      steam
      # keep-sorted end
    ];
  };
}
