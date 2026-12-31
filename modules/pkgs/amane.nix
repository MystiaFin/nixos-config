{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  makeWrapper,
  cargo,
  rustc,
  pkg-config,
  fontconfig,
  freetype,
  expat,
  wayland,
  libxkbcommon,
  vulkan-loader,
  libpulseaudio,
  linux-pam,
}:

let
  # amane links these when it builds a shell
  libraries = [
    fontconfig
    freetype
    expat
    wayland
    libxkbcommon
    vulkan-loader
    libpulseaudio
    linux-pam
  ];
in
stdenv.mkDerivation rec {
  pname = "amane";
  version = "0.1.3";

  # the finished program from the release page, so nothing is compiled
  src = fetchurl {
    url = "https://github.com/MystiaFin/amane/releases/download/v${version}/amane-x86_64-linux.tar.gz";
    hash = "sha256-WfvjWj3dFHFsoEvmiiU77ECA+Rl99UwwgEVU2Gf04qY=";
  };

  sourceRoot = ".";

  nativeBuildInputs = [
    autoPatchelfHook
    makeWrapper
  ];

  buildInputs = [ stdenv.cc.cc.lib ];

  installPhase = ''
    install -D amane $out/bin/amane
  '';

  # the cli runs cargo on the user's config, so it carries its own toolchain
  postFixup = ''
    wrapProgram $out/bin/amane \
      --prefix PATH : ${lib.makeBinPath [ cargo rustc pkg-config stdenv.cc ]} \
      --prefix PKG_CONFIG_PATH : ${lib.makeSearchPathOutput "dev" "lib/pkgconfig" libraries} \
      --prefix LIBRARY_PATH : ${lib.makeLibraryPath [ linux-pam ]} \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath [ vulkan-loader wayland ]}
  '';
}
