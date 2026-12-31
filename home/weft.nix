{
  config,
  lib,
  pkgs,
  ...
}:
let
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
in
{
  # weft, the language server for the notes in ~/workflow/thoughts.
  # Source: ~/workflow/weft.
  home.packages = [ pkgs.weft ];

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
}
