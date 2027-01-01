{ inputs, username, ... }:
{
  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    backupFileExtension = "hm-backup";
    extraSpecialArgs = { inherit username; };
    users.${username}.imports = [
      inputs.hibi.homeModules.default
      ../home
    ];
  };
}
