{
  config,
  lib,
  pkgs,
  ...
}:
let
  home = config.home.homeDirectory;
  vault = "${home}/workflow/thoughts";
  log = "${home}/Library/Logs/weft-sync.log";
  # The last day whose change lists are written.
  listed = "${config.xdg.stateHome}/weft-sync/listed-through";

  # Vault sync, replacing obsidian-git and obsidian-list-modified; see
  # weft/sync.nu.
  sync = pkgs.writers.writeNuBin "weft-sync" {
    makeWrapperArgs = [
      # git and gpg come from Nix; ssh is left to /usr/bin, whose UseKeychain
      # unlocks the GitHub key from launchd.
      "--prefix"
      "PATH"
      ":"
      (lib.makeBinPath [
        pkgs.git
        pkgs.weft
      ])
      "--set"
      "WEFT_VAULT"
      vault
      "--set"
      "WEFT_LISTED"
      listed
    ];
  } (builtins.readFile ./weft/sync.nu);

  # `weft` on PATH: `weft sync` runs the sync above, anything else goes to
  # weft itself. Sync stays here rather than in weft because it is this
  # machine's git policy, not something a public tool should carry.
  cli = pkgs.writeShellApplication {
    name = "weft";
    text = ''
      if [ "''${1:-}" = sync ]; then
        shift
        exec ${sync}/bin/weft-sync "$@"
      fi
      exec ${pkgs.weft}/bin/weft "$@"
    '';
  };

  # Run by launchd every minute. Leaves at once, without starting Nushell,
  # while the status file in the vault says no backup is due (see
  # weft/sync.nu, which looks again once it holds the lock).
  # /bin/sh and Apple's jq, which start about twice as fast as Nix's.
  due = pkgs.writeScript "weft-sync-due" ''
    #!/bin/sh
    if /usr/bin/jq -eRs '
      def whole: type == "number" and . >= 0 and . == floor;
      length <= 65536 and (fromjson
        | (.version | whole) and .version >= 1
          and (.by | type) == "string" and .by != ""
          and (.next | whole) and .next <= 100000000000
          and ((now | floor) as $now | $now < .next and .next - $now <= 2 * (
            if (.interval | whole) and .interval > 0
            then [([.interval, 60] | max), 604800] | min
            else 1800
            end)))
    ' ${lib.escapeShellArg "${vault}/.git/hibi-backup.json"} >/dev/null 2>&1; then
      exit 0
    fi
    exec ${sync}/bin/weft-sync due
  '';

  # Link styling in Helix; see weft/helix/README.md.
  grammars = [ "daylink" ];
  grammar =
    name:
    pkgs.tree-sitter.buildGrammar {
      language = name;
      version = "0.1.0";
      src = ./weft/helix/${name};
    };
  # Helix's own Markdown queries with the additions appended: a query file in
  # the user runtime replaces the bundled one entirely.
  markdownInline =
    file:
    builtins.readFile "${config.programs.helix.package.runtime}/queries/markdown.inline/${file}"
    + builtins.readFile ./weft/helix/markdown-inline-${file};

  agent = command: extra: {
    enable = true;
    config = {
      ProgramArguments = command;
      StandardOutPath = log;
      StandardErrorPath = log;
    }
    // extra;
  };
in
{
  # weft, the language server for the notes in ~/workflow/thoughts, and the
  # sync that replaced obsidian-git. Source: ~/workflow/weft.
  home.packages = [ cli ];

  programs.helix.languages = {
    language = [
      {
        name = "markdown";
        roots = [
          ".weft"
          ".obsidian"
          ".git"
        ];
        "language-servers" = [ "weft" ];
      }
    ]
    ++ map (name: {
      inherit name;
      scope = "source.${name}";
      injection-regex = "^${name}$";
      file-types = [ ];
      grammar = name;
    }) grammars;
    language-server.weft.command = "${pkgs.weft}/bin/weft";
  };

  xdg.configFile = {
    "helix/runtime/queries/markdown.inline/highlights.scm".text = markdownInline "highlights.scm";
    "helix/runtime/queries/markdown.inline/injections.scm".text = markdownInline "injections.scm";
  }
  // lib.mergeAttrsList (
    map (name: {
      "helix/runtime/grammars/${name}.so".source = "${grammar name}/parser";
      "helix/runtime/queries/${name}/highlights.scm".source = ./weft/helix/${name}/queries/highlights.scm;
    }) grammars
  );

  launchd.agents = {
    weft-sync = agent [ "${due}" ] { StartInterval = 60; };
    weft-sync-login = agent [ "${sync}/bin/weft-sync" "login" ] { RunAtLoad = true; };
  };
}
