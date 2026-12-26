local ls = require("luasnip")
local fmt = require("luasnip.extras.fmt").fmt
local i = ls.insert_node

ls.add_snippets("nix", {
	ls.snippet({ trig = "devshell", desc = "flake with a dev shell" }, fmt([[
{
  description = "<>";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { nixpkgs, ... }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
    in
    {
      devShells.${system}.default = pkgs.mkShell {
        packages = with pkgs; [
          <>
        ];
      };
    };
}
]], { i(1, "dev shell"), i(0) }, { delimiters = "<>" })),
})
