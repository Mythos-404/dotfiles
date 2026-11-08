{pkgs, ...}: {
  package = pkgs.stdenvNoCC.mkDerivation {
    pname = "grub-theme-angle";
    version = "2.0.0";

    src = ./acacia;

    dontBuild = true;

    installPhase = ''
      runHook preInstall
      mkdir -p "$out"
      cp -r "$src"/. "$out"/
      runHook postInstall
    '';
  };
}
