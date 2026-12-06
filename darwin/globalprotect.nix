{ lib, pkgs, ... }:
{
  system.activationScripts.postActivation.text = "${lib.getExe pkgs.nushell} --no-config-file ${./globalprotect-setup.nu}";
}
