{
  config,
  pkgs,
  inputs,
  ...
}:

{
  imports = [
    ./kitty.nix
    ./niri.nix
  ];

  home.packages = with pkgs; [
    kitty
    # lwjgl picks egl on wayland but sdl3 falls back to x11/glx on niri, so force lwjgl to glx too.
    # sdl on wayland instead hits an egl-wayland2 bug on nvidia offload (second window: EGL_BAD_DISPLAY)
    (symlinkJoin {
      name = "prismlauncher";
      paths = [ prismlauncher ];
      nativeBuildInputs = [ makeWrapper ];
      postBuild = ''
        wrapProgram $out/bin/prismlauncher --set JDK_JAVA_OPTIONS -Dorg.lwjgl.opengl.contextAPI=native
        # show up as "Minecraft" in the launcher
        desktop=share/applications/org.prismlauncher.PrismLauncher.desktop
        rm $out/$desktop
        sed 's/^Name=.*/Name=Minecraft/' ${prismlauncher}/$desktop > $out/$desktop
      '';
    })
    osu-lazer-bin
    kdePackages.kdenlive
    inputs.zen-browser.packages.${pkgs.stdenv.hostPlatform.system}.default
    inputs.whatsup-rs.packages.${pkgs.stdenv.hostPlatform.system}.default
    ungoogled-chromium
    teams-for-linux
  ];

  home.sessionVariables = {
    TERMINAL = "kitty";
  };

  pjsk-cursor.character = "akiyama-mizuki";
}
