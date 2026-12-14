{
  config,
  lib,
  pkgs,
  pkgsUnstable,
  ...
}:
let
  # Claude Code status line: shows which account is logged in.
  # Reads the OAuth email from the config dir's .claude.json and prints a
  # red "Work Account" box for hypervolt mail, or a green "Personal Account"
  # box for the personal Gmail. Any other account prints nothing.
  claudeStatusline = pkgs.writeShellApplication {
    name = "claude-statusline";
    runtimeInputs = [ pkgs.jq ];
    text = ''
      # The status line JSON arrives on stdin; this script does not need it.
      cat >/dev/null

      cfg="''${CLAUDE_CONFIG_DIR:-$HOME/.config/claude}/.claude.json"
      email=$(jq -r '.oauthAccount.emailAddress // empty' "$cfg" 2>/dev/null || true)
      email=''${email,,}

      case "$email" in
        *@hypervolt.co.uk)
          printf '\e[41;97m Work Account \e[0m\n'
          ;;
        toniogela89@gmail.com)
          printf '\e[42;30m Personal Account \e[0m\n'
          ;;
      esac
    '';
  };
in
{
  home.packages = [
    pkgsUnstable.claude-code
    pkgs.nodejs_26
  ];
  home.sessionVariables.CLAUDE_CONFIG_DIR = "${config.home.homeDirectory}/.config/claude";
  home.sessionVariables.NODE_EXTRA_CA_CERTS = "${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt";

  # settings.json is a mutable file (Claude Code and /config write to it), so
  # merge only the statusLine key instead of symlinking the whole file.
  home.activation.claudeStatusLine = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    settings="${config.home.homeDirectory}/.config/claude/settings.json"
    if [ -f "$settings" ]; then
      tmp=$(mktemp)
      if ${pkgs.jq}/bin/jq --arg cmd "${claudeStatusline}/bin/claude-statusline" \
          '.statusLine = {type: "command", command: $cmd, padding: 0}' "$settings" > "$tmp"; then
        cat "$tmp" > "$settings"
      fi
      rm -f "$tmp"
    fi
  '';
}
