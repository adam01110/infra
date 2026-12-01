{
  outputs = {self, ...} @ args: let
    pins = import ./.tack {overrides = args.tackOverrides or {};};
    inputs = pins // {self = self // {inherit inputs;};};
  in
    pins.flake-parts.lib.mkFlake {inherit inputs;} (pins.import-tree ./modules);
}
