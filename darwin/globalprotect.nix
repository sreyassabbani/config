{ lib, pkgs, ... }:
let
  setup = pkgs.writeShellApplication {
    name = "setup-globalprotect";
    bashOptions = [ ];
    text = builtins.readFile ./globalprotect-setup.sh;
  };
in
{
  system.activationScripts.postActivation.text = lib.getExe setup;
}
