{ pkgs, ... }:

{
  home.packages = with pkgs; [
    lua-language-server
    intelephense
    vscode-langservers-extracted
    tailwindcss-language-server
    svelte-language-server
    typescript-language-server
    nil
    go
    gopls
    nodejs
    typst
    texliveFull
    pandoc
    pkg-config
    cargo-binstall
    kdePackages.qtdeclarative
    clang
    clang-tools
    (python3.withPackages (ps: with ps; [
      pdfplumber
      openpyxl
      pandas
      requests
    ]))
  ];

  # binaries from `cargo install`
  home.sessionPath = [ "$HOME/.cargo/bin" ];
}
