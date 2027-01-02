{ pkgs, ... }:

{
  programs.fish = {
    enable = true;

    shellAliases = {
      ll = "lsd -l";
      ls = "lsd";
      la = "lsd -a";
      lla = "lsd -la";
      vim = "nvim";
      vi = "nvim";
      project = "wl-mirror --scaling fit eDP-1";
      amane-ex = "env AMANE_CONFIG=$HOME/Projects/amane/cli/template/example amane";
    };

    interactiveShellInit = ''
      set -g fish_greeting ""
      set fish_color_command yellow --bold

      # only a failed update is worth a line in every new shell
      if test -e /var/lib/nixos-update/failed
          echo "nixos update failed: details in the Updates app"
      end
    '';

    functions = {
      # rebuild from anywhere; host defaults to this machine, `nrs kanade` picks another
      nrs = ''
        set -l host (hostname)
        if set -q argv[1]
            set host $argv[1]
        end

        sudo nixos-rebuild switch --flake "$HOME/nixos#$host"
      '';

      hms = ''
        set -l host (hostname)
        if set -q argv[1]
            set host $argv[1]
        end

        home-manager switch --flake "$HOME/nixos#$host"
      '';

      # nix develop always opens bash; open fish unless a command or build phase is given
      nix = ''
        if test "$argv[1]" = develop
            and not string match -qr '^(-c|--command|--help|--build|--check|--configure|--install|--installcheck|--unpack|--phase)$' -- $argv
            command nix $argv -c fish
        else
            command nix $argv
        end
      '';

      fish_prompt = ''
        set -l last_status $status
        set -l b (set_color --bold)
        set -l d (set_color brblack)
        set -l n (set_color normal)
        set -l r (set_color red)
        set -l w (set_color --bold white)
        set -l y (set_color yellow)

        # tmux shows a direnv label while @direnv is set; DIRENV_DIR alone is also set when loading failed
        if set -q TMUX_PANE
            if set -q DIRENV_DIR; and set -q IN_NIX_SHELL
                command tmux set-option -p -t $TMUX_PANE @direnv loaded
            else
                command tmux set-option -pu -t $TMUX_PANE @direnv
            end
        end

        echo -n $d"╭─ "$d"["$w(prompt_pwd)$d"]"$n

        if command -sq git; and command git rev-parse --is-inside-work-tree >/dev/null 2>&1
            set -l branch (command git branch --show-current 2>/dev/null)
            if test -z "$branch"
                set branch (command git rev-parse --short HEAD 2>/dev/null)
            end

            if test -n "$branch"
                echo -n $d"("$y$branch$d")"$n
                if not command git diff --no-ext-diff --quiet --ignore-submodules 2>/dev/null
                   or not command git diff --cached --no-ext-diff --quiet --ignore-submodules 2>/dev/null
                    echo -n $r"*"$n
                end
            end
        end

        echo
        echo -n $d"╰─ "
        if test $last_status -eq 0
            echo -n $b"λ "$n
        else
            echo -n $r"λ "$n
        end
      '';
    };
  };

  # tmux keeps the "already sourced" guard from when its server started, so shells it
  # opens would skip session vars added by a later hms; conf.d runs before they are loaded
  xdg.configFile."fish/conf.d/fresh-session-vars.fish".text = ''
    set -e __HM_SESS_VARS_SOURCED
  '';

  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;

    config.global = {
      hide_env_diff = true;
      log_format = "-";
    };
  };

  home.packages = with pkgs; [
    lsd
    git
  ];
}
