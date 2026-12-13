{lib}:
builtins.readDir ./.
|> lib.filterAttrs (name: type: type == "regular" && name != "default.nix" && lib.hasSuffix ".nix" name)
|> lib.attrNames
|> lib.foldl' (acc: file: acc // (import (./. + "/${file}"))) {}
