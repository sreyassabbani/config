{
  config,
  lib,
  pkgs,
  ...
}:
let
  home = config.home.homeDirectory;
  vault = "${home}/workflow/thoughts";
  log = "${home}/Library/Logs/hibi-backup.log";

  job = args: extra: {
    enable = true;
    config = {
      ProgramArguments = [
        (lib.getExe pkgs.hibi-backup)
      ]
      ++ args
      ++ [
        "--notify"
        vault
      ];
      # git comes from Nix; ssh is left to /usr/bin, whose UseKeychain unlocks
      # the GitHub key from launchd.
      EnvironmentVariables.PATH = "${lib.makeBinPath [ pkgs.git ]}:/usr/bin:/bin:/usr/sbin:/sbin";
      StandardOutPath = log;
      StandardErrorPath = log;
    }
    // extra;
  };
in
{
  # Backs up the notes in ~/workflow/thoughts while Hibi is closed, and writes
  # the daily lists of days it wasn't open. Hibi does the same while it is
  # open; the two share a lock and a schedule in the vault's git folder, and
  # Hibi's settings say how often. By hand: `hibi-backup ~/workflow/thoughts`.
  home.packages = [ pkgs.hibi-backup ];

  launchd.agents = {
    # Woken every minute; leaves at once unless a backup is due.
    hibi-backup = job [ "--due" ] { StartInterval = 60; };
    hibi-backup-login = job [ "--pull" ] { RunAtLoad = true; };
  };
}
