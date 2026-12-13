{lib, ...}: let
  byNameDir = ../../pkgs/by-name;

  # RFC-140 style `pkgs/by-name/<shard>/<name>/package.nix` auto-loader
  loadByName = callPackage: dir:
    builtins.readDir dir
    |> lib.filterAttrs (_: type: type == "directory")
    |> lib.attrNames
    |> lib.concatMap (
      shard:
        builtins.readDir (dir + "/${shard}")
        |> lib.filterAttrs (_: type: type == "directory")
        |> lib.attrNames
        |> map (
          name:
            lib.nameValuePair name (callPackage (dir + "/${shard}/${name}/package.nix") {})
        )
    )
    |> builtins.listToAttrs;
in {
  flake.overlays.local = final: _prev: loadByName final.callPackage byNameDir;

  perSystem = {pkgs, ...}: {
    packages = loadByName pkgs.callPackage byNameDir;
  };
}
