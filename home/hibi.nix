# Hibi, which also backs up the notes in ~/workflow/thoughts every 30 minutes, whether or not it
# is open. By hand: `hibi-backup ~/workflow/thoughts`.
{
  programs.hibi = {
    enable = true;
    # The app is installed with `tools/install-native` from ~/workflow/hibi.
    package = null;
    backup.pullAtLogin = true;
    # What is changed in the app applies over this; its Settings > Copy as Nix brings it here.
    settings = {
      backups.committer = "backup[bot] <backup@local.invalid>";
      editor = {
        padding = 40;
        spellCheck = false;
      };
      hotkeys = {
        open = "alt+super+o";
        quick-open = "super+o";
      };
      recovery.openAtLaunch = true;
      window.lowercaseUi = true;
    };
    workspaces."~/workflow/thoughts" = {
      backups = true;
      backupsWhenClosed = true;
    };
  };
}
