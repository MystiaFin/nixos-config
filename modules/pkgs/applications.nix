{
  pkgs,
  pkgs-unstable,
  pkgs-built,
  pkgs-unstable-built,
  inputs,
  ...
}:
{
  # claude code comes from anthropic's own installer, which updates itself into ~/.local/bin
  home.sessionPath = [ "$HOME/.local/bin" ];

  home.packages = with pkgs; [
    pcmanfm
    yazi
    inputs.yapfast.packages.${pkgs.system}.yapfast
    # Vencord nags on Vesktop < 1.6.9; stable lags. 1.6.9's built-in RPC fetches Discord's
    # live game list and matches Prism Launcher natively, so the old arRPC patch is gone.
    # Fix game detection: Discord changed setObservedGamesCallback's signature so Vesktop's hook stopped
    # applying, and Steam games get matched on the SLR wrapper instead of the game's exe.
    # Applied in postPatch since `patches` feeds the pnpm deps hash.
    (pkgs-unstable-built.vesktop.overrideAttrs (old: {
      postPatch = (old.postPatch or "") + ''
        patch -p1 < ${./patches/vesktop-game-detection.patch}
      '';
    }))
    zed-editor
    obsidian
    vlc
    showmethekey
    onlyoffice-desktopeditors
		dust
    libreoffice
    qalculate-gtk
    obs-studio
    inkscape-with-extensions
    localsend
    pkgs-unstable.anydesk
    rustdesk-flutter
    qbittorrent-enhanced
    aerc
    rofi
    pkgs-built.stirling-pdf-desktop
    losslesscut-bin
    wineWow64Packages.stable
    winetricks
    kdePackages.gwenview
    zathura
    zathuraPkgs.zathuraWrapper
		quickshell
		spotdl
		lazygit
		nix-search-tv
		telegram-desktop
		# nixpkgs lags behind upstream; inline image previews landed 2026-09-29 and need go 1.27
		((pkgs-unstable-built.discordo.override { buildGoModule = pkgs-unstable-built.buildGo127Module; }).overrideAttrs (old: {
			version = "0-unstable-2026-11-12";
			src = pkgs.fetchFromGitHub {
				owner = "ayn2op";
				repo = "discordo";
				rev = "61e975dc9763adbc546fd3b81496a6682c4d36a8";
				hash = "sha256-WBPKralbJp0zdx+z/ezRZnlkkHecuJ4YJ9nx6Dz7FCQ=";
			};
			vendorHash = "sha256-04HOQ5NHe85bhysVLASmRf5ZTp/iWsqj8YeOrmt/Fno=";
			# guild icons in a rail beside the channels of one guild, like Discord
			patches = (old.patches or [ ]) ++ [ ./patches/discordo-guild-icons.patch ];
		}))
  ];
  # set per key, so thunar can still save the rest of its settings
  xfconf.settings.thunar-volman = {
    "automount-drives/enabled" = true;
    "automount-media/enabled" = true;
    "autoplay-audio-cds/enabled" = true;
    "autoplay-video-cds/enabled" = true;
  };
  # force: replaces the uca.xml thunar wrote itself (its one action is kept below)
  xdg.configFile."Thunar/uca.xml" = {
    force = true;
    text = ''
      <?xml version="1.0" encoding="UTF-8"?>
      <actions>
      <action>
      	<icon>utilities-terminal</icon>
      	<name>Open Terminal Here</name>
      	<submenu></submenu>
      	<unique-id>1785897717360669-1</unique-id>
      	<command>exo-open --working-directory %f --launch TerminalEmulator</command>
      	<description>Example for a custom action</description>
      	<range></range>
      	<patterns>*</patterns>
      	<startup-notify/>
      	<directories/>
      </action>
      <action>
      	<icon>application-pdf</icon>
      	<name>Combine into PDF</name>
      	<submenu></submenu>
      	<unique-id>combine-pdf</unique-id>
      	<command>combine-pdf %F</command>
      	<description>Merge the selected images and PDFs into combined.pdf</description>
      	<range></range>
      	<patterns>*.pdf;*.PDF;*.png;*.PNG;*.jpg;*.JPG;*.jpeg;*.JPEG;*.tif;*.tiff;*.webp</patterns>
      	<image-files/>
      	<other-files/>
      </action>
      </actions>
    '';
  };
}
