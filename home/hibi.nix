# Hibi, which also backs up the notes in ~/workflow/thoughts every 30 minutes, whether or not it
# is open. By hand: `hibi-backup ~/workflow/thoughts`.
{
  programs.hibi = {
    enable = true;
    # The app is installed with `tools/install-native` from ~/workflow/hibi.
    package = null;
    backup.pullAtLogin = true;
    workspaces."~/workflow/thoughts" = {
      backups = true;
      backupsWhenClosed = true;
    };
  };
}
