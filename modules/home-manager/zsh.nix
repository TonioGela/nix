{
  lib,
  pkgs,
  pkgsUnstable,
  config,
  ...
}:
let
  dotDir = ".config/zsh";
  absoluteDotDir = "${config.home.homeDirectory}/${dotDir}";
  opts = [
    "combining_chars"
    "no_beep"
    "no_prompt_bang"
    "no_prompt_subst"
    "prompt_percent"
    "menu_complete"
    "auto_list"
    "always_to_end"
    "list_packed"
    "hist_verify"
    "extended_glob"
  ];

  zoxide = lib.getExe pkgs.zoxide;
  git = lib.getExe config.programs.git.package;
  eza = lib.getExe pkgs.eza;
  bat = lib.getExe pkgs.bat;
  zathura = "zathura";

  prompt_init = ''
    # Clone if necessary and source gitstatus
    if [[ ! -e ${absoluteDotDir}/gitstatus ]]; then
      ${git} clone --depth=1 https://github.com/romkatv/gitstatus.git ${absoluteDotDir}/gitstatus
    fi

    source ${absoluteDotDir}/gitstatus/gitstatus.plugin.zsh
    gitstatus_start 'MY_PROMPT'

    # zcompile if necessary, autoload the prompt and add it to precmd_functions
    [[ ${absoluteDotDir}/create_prompt.zwc -nt ${absoluteDotDir}/create_prompt ]] || zcompile -M ${absoluteDotDir}/create_prompt ${absoluteDotDir}/create_prompt.zwc
    autoload -Uz create_prompt
    precmd_functions+=(create_prompt)'';

  comp_settings = ''
    [[ ${absoluteDotDir}/zcompdump.zwc -nt ${absoluteDotDir}/zcompdump ]] || zcompile -R ${absoluteDotDir}/zcompdump ${absoluteDotDir}/zcompdump.zwc
    _comp_options+=(globdots) # Complete with hidden files too
    zstyle ':completion:*' menu select'';

  # Full compinit (with the slow security audit) at most once a day, otherwise
  # trust the existing dump. Dropped by the activation script on every switch.
  completion_init = ''
    autoload -Uz compinit
    local zcd=${absoluteDotDir}/zcompdump
    local -a zcd_fresh=( $zcd(N.mh-24) )
    if (( $#zcd_fresh )); then
      compinit -C -d $zcd
    else
      rm -f $zcd
      compinit -d $zcd
    fi'';

  zoxide_init = ''
    [[ ${absoluteDotDir}/zoxide_init.zwc -nt ${absoluteDotDir}/zoxide_init ]] || zcompile -M ${absoluteDotDir}/zoxide_init ${absoluteDotDir}/zoxide_init.zwc
    autoload -Uz zoxide_init && zoxide_init'';

  custom_functions = ''
    function zat() {
      command ${zathura} $@ &>/dev/null &|
    }

    function meteo() {
      local list_flag=0
      local positional_arg
      local options

      zparseopts -D -E l=list_flag
      positional_arg=$1

      [[ -n $list_flag ]] && options="FQ" || options="FQ0"

      curl "wttr.in/''${positional_arg:-Milan}?''$options"
    }

    function cat() {
      for i in "$@"
      do
        if [[ -d "$i" ]] then
          ${eza} -l --group-directories-first -sname --git --icons=auto "$i"
        elif [[ -f "$i" ]] then
          ${bat} --plain "$i"
        fi
      done
    }

    function \$ { eval "''${(q)@}" }

    ${config.zsh.extraFunctions}
  '';
in
{
  options = {
    zsh.extraFunctions = pkgs.lib.mkOption {
      type = pkgs.lib.types.str;
      description = "Extra functions to put into .zshrc";
      default = "";
    };

    zsh.extraAliases = pkgs.lib.mkOption {
      type = pkgs.lib.types.attrsOf pkgs.lib.types.str;
      description = "Extra aliases to put into .zshrc";
      default = { };
    };

    zsh.extraSessionVariables = pkgs.lib.mkOption {
      type = pkgs.lib.types.attrsOf pkgs.lib.types.str;
      description = "Extra env variables to put into .zshrc";
      default = { };
    };

    zsh.extraEnv = pkgs.lib.mkOption {
      type = pkgs.lib.types.str;
      description = "Extra env to put into .zshenv. It could be useful to put `eval \`/usr/libexec/path_helper -s\`` on darwin";
      default = "";
    };
  };

  config = {
    home.packages = [
      pkgs.zoxide
      pkgs.eza
      pkgs.bat
      pkgs.fd
      pkgs.fzf
      pkgs.icdiff
      pkgs.ripgrep
    ];

    home.file."${dotDir}/create_prompt".text = ''
      create_prompt() {
        local GIT_STATUS

        if gitstatus_query MY_PROMPT && [[ $VCS_STATUS_RESULT == ok-sync ]]; then
          GIT_STATUS=" ''${''${VCS_STATUS_LOCAL_BRANCH:-@''${VCS_STATUS_COMMIT}}//\%/%%}" # escape %
          (( VCS_STATUS_NUM_STAGED || VCS_STATUS_NUM_UNSTAGED || VCS_STATUS_NUM_UNTRACKED )) && GIT_STATUS+='*'
          (( VCS_STATUS_COMMITS_BEHIND || VCS_STATUS_COMMITS_AHEAD)) && GIT_STATUS+=" "
          (( VCS_STATUS_COMMITS_BEHIND )) && GIT_STATUS+="⇣"
          (( VCS_STATUS_COMMITS_AHEAD ))  && GIT_STATUS+="⇡"
        fi

        PROMPT="%F{blue}%~%F{red}''${GIT_STATUS} %B%F{%(?/green/red)}❯%f%b "
      }
    '';

    home.activation.zoxide = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      ${zoxide} init zsh > ${absoluteDotDir}/zoxide_init
    '';

    # Force a full compinit on the next shell so new completions appear after a switch
    home.activation.zcompdumpReset = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      rm -f ${absoluteDotDir}/zcompdump
    '';

    programs.direnv = {
      enable = true;
      enableZshIntegration = true;
      nix-direnv.enable = true;
      silent = true;
      # stdlib = "";
      config = {
        disable_stdin = true;
        strict_env = true;
        hide_env_diff = true;
        log_format = "-";
        log_filter = "^$";
        warn_timeout = "2s";
      };
    };

    xdg.desktopEntries."org.pwmt.zathura" = lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
      name = "Zathura";
      noDisplay = true;
    };

    programs.zsh = {
      enable = true;
      autocd = false;
      # EDITOR=nvim would otherwise make zsh pick vi mode
      defaultKeymap = "emacs";
      cdpath = [ ];
      dotDir = absoluteDotDir;

      shellAliases = (
        config.zsh.extraAliases
        // {
          ls = "${eza} -l --group-directories-first -sname --git --icons=auto";
          cp = "cp -i";
          mv = "mv -i";
          rm = "rm -i";
        }
      );

      shellGlobalAliases = { };

      enableCompletion = true;
      completionInit = completion_init;
      zprof.enable = false;
      syntaxHighlighting.enable = false;

      # I do this manually
      historySubstringSearch.enable = false;

      autosuggestion.enable = false;
      history = {
        path = "${absoluteDotDir}/zsh_history";
        append = true;
        expireDuplicatesFirst = true;
        extended = true;
        ignoreAllDups = true;
        ignoreDups = true;
        saveNoDups = true;
        findNoDups = true;
        save = 100000000;
        size = 1000000000;
      };

      sessionVariables = (
        config.zsh.extraSessionVariables
        // {
          EDITOR = "nvim";
          VISUAL = "nvim";
          LESSHISTFILE = "-";
          LANG = "en_GB.UTF-8";
          GPG_TTY = "''$(tty)";
          MANPAGER = "less -R --use-color -Dd+r -Du+b";
          BAT_THEME = "Nord";
          FZF_DEFAULT_OPTS = "--style minimal --border --reverse --highlight-line --margin=1,25%  --height=20%";
          NO_TEST_LOGS = "1";
          SBT_OPTS = "-Xmx10G";
        }
      );

      initContent = lib.mkMerge [
        (lib.mkOrder 500 ''
          if [ -e '/nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh' ]; then
            . '/nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh'
          fi

          disable log
          setopt ${builtins.concatStringsSep " " opts}

          fpath+=(${absoluteDotDir})

          ${prompt_init}'')
        (lib.mkOrder 550 comp_settings)
        (lib.mkOrder 1000 ''
          # Running `bindkey` shows all the bindings
          # Running `zle -al` shows all the existing widgets
          # Running `cat -v` outputs the written form of a key combination
          autoload -Uz history-search-end
          autoload -Uz edit-command-line
          zle -N history-beginning-search-backward-end history-search-end
          zle -N history-beginning-search-forward-end history-search-end
          zle -N edit-command-line
          bindkey "^[[A" history-beginning-search-backward-end
          bindkey "^[[B" history-beginning-search-forward-end
          bindkey "^[[1;9D" beginning-of-line
          bindkey "^[[1;9C" end-of-line
          bindkey "^[[1;2D" backward-word # shift+left
          bindkey "^[[1;2C" forward-word  # shift+right
          bindkey "^[[1;3D" backward-word # alt+left
          bindkey "^[[1;3C" forward-word  # alt+right
          bindkey "^[[1;10D" backward-word
          bindkey "^[[1;10C" forward-word
          bindkey "^[[1;5D" backward-word  # ctrl+left
          bindkey "^[[1;5C" forward-word   # ctrl+right
          bindkey "^[[H" beginning-of-line # home
          bindkey "^[[F" end-of-line       # end
          bindkey "^[[3~" delete-char      # delete
          bindkey "^E" edit-command-line
          bindkey "^[^?" vi-kill-eol
          bindkey "^U" vi-kill-line
        '')
        (lib.mkOrder 1500 ''
          ${zoxide_init}

          ${custom_functions}
        '')
      ];

      envExtra = ''
        setopt no_global_rcs
        ${config.zsh.extraEnv}
      '';
    };
  };
}
