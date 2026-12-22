{ config, pkgs, ... }:

let
  # Main terminal of the host (same one the niri keybind uses).
  terminal = config.custom.niri.terminal;

  # Terminal-specific arguments. `class` is the window class/app-id, `title`
  # the window title, and "$VAULT" the shell var holding the working directory.
  openArgs = class: title: kittyOpts:
    if terminal == "foot" then
      "--working-directory \"$VAULT\" --app-id ${class} --title \"${title}\""
    else
      "--directory \"$VAULT\" --class ${class} -T \"${title}\" ${kittyOpts}";

  mkScript = name: { class, title, inputs, kittyOpts ? "-o background_opacity=0.9" }: pkgs.writeShellApplication {
    inherit name;
    runtimeInputs = [ pkgs.zsh config.programs.neovim.finalPackage ] ++ inputs ++ [ pkgs.${terminal} ];
    text = pkgs.lib.replaceStrings
      [ "@TERMINAL@" "@TERMINAL_FLAGS@" ]
      [ terminal (openArgs class title kittyOpts) ]
      (builtins.readFile ../../scripts/${name}.sh);
  };
in {
  home.packages = [
    (mkScript "journal" {
      class = "obsidian-journal";
      title = "Journal";
      inputs = [ pkgs.coreutils pkgs.gnused pkgs.findutils ];
    })
    (mkScript "obsidian-todo" {
      class = "obsidian-todo";
      title = "Obsidian TODO";
      inputs = [ ];
    })
    (mkScript "claude-term" {
      class = "claude-term";
      title = "Claude";
      inputs = [ pkgs.tmux pkgs.coreutils ];
      # keep kitty.conf's own opacity
      kittyOpts = "";
    })
    (pkgs.writeShellApplication {
      name = "project-launcher";
      runtimeInputs = with pkgs; [ foot rofi tmux libnotify gawk ];
      text = builtins.readFile ../../scripts/project-launcher.sh;
    })
    (pkgs.writeShellApplication {
      name = "tmux-boot";
      runtimeInputs = with pkgs; [ tmux ];
      text = builtins.readFile ../../scripts/tmux-boot.sh;
    })
    # search nixpkgs, preview on the right
    (pkgs.writeShellApplication {
      name = "ns";
      runtimeInputs = with pkgs; [ nix-search-tv fzf ];
      text = ''nix-search-tv print --indexes nixpkgs | fzf --exact --scheme history --preview 'nix-search-tv preview --indexes nixpkgs {}' --preview-window wrap "$@"'';
    })
    (pkgs.writeShellApplication {
      name = "combine-pdf";
      runtimeInputs = with pkgs; [ img2pdf qpdf libnotify coreutils ];
      text = builtins.readFile ../../scripts/combine-pdf.sh;
    })
  ];

  home.file.".config/scripts/project-launcher-theme.rasi".source =
    ../../scripts/project-launcher-theme.rasi;
}
