{ pkgs, lib, ... }:

let
  # Official prebuilt Neovim release: downloaded + unpacked, never compiled.
  # Bump: change `version` and `hash` (sha256 "digest" of the asset on
  # https://github.com/neovim/neovim/releases, as SRI).
  # The binary links against the host glibc (fine on Fedora; NixOS would
  # need autoPatchelfHook).
  neovim = pkgs.stdenvNoCC.mkDerivation rec {
    pname = "neovim-bin";
    version = "0.13.0";
    src = pkgs.fetchurl {
      url = "https://github.com/neovim/neovim/releases/download/v${version}/nvim-linux-x86_64.tar.gz";
      hash = "sha256-xXKfcvThkotamGI39rngdRRxckc0OJw9YRDauFeoBaA=";
    };
    dontConfigure = true;
    dontBuild = true;
    dontFixup = true; # keep the upstream binary byte-for-byte
    installPhase = "cp -r . $out";
  };
in
{
  packages = [
    pkgs.git
    pkgs.ripgrep # telescope live_grep, obsidian.nvim search
    pkgs.fd # telescope find_files
    pkgs.gnumake # LuaSnip `make install_jsregexp`
    pkgs.tree-sitter # nvim-treesitter (main) builds parsers with the CLI
    pkgs.curl # nvim-treesitter parser downloads, lazy.nvim
  ];

  # `nvim` runs Neovim fully sandboxed to this repository:
  #   config -> $DEVENV_ROOT            (stdpath "config", via symlink)
  #   data/state/cache -> $DEVENV_ROOT/.nvim/{data,state,cache}
  # The XDG overrides are scoped to the nvim process (not the whole shell), so
  # other tools keep reading ~/.config. Git is pinned to the real global config
  # so Neogit/fugitive keep your identity inside the sandbox.
  scripts.nvim = {
    description = "Neovim 0.13 with config/state isolated to this repo";
    exec = ''
      orig_config="''${XDG_CONFIG_HOME:-$HOME/.config}"
      root="$DEVENV_ROOT/.nvim"
      mkdir -p "$root/config" "$root/data" "$root/state" "$root/cache"
      ln -sfn "$DEVENV_ROOT" "$root/config/nvim"
      export PYWAL_CACHE_DIR="''${PYWAL_CACHE_DIR:-''${XDG_CACHE_HOME:-$HOME/.cache}/wal}" # lua/wal.lua
      if [ -z "''${GIT_CONFIG_GLOBAL:-}" ] && [ -f "$orig_config/git/config" ]; then
        export GIT_CONFIG_GLOBAL="$orig_config/git/config"
      fi
      export XDG_CONFIG_HOME="$root/config" \
        XDG_DATA_HOME="$root/data" \
        XDG_STATE_HOME="$root/state" \
        XDG_CACHE_HOME="$root/cache"
      unset NVIM_APPNAME
      exec ${neovim}/bin/nvim "$@"
    '';
  };

  # Format on commit, the same way conform.nvim formats in the editor
  # (lua/configs/conform.lua). Installed into .git/hooks by `devenv shell`;
  # `devenv test` runs them over the whole repo.
  git-hooks.hooks = {
    stylua.enable = true; # reads stylua.toml
    nixfmt = {
      enable = true;
      settings.width = 80; # conform: nixfmt --width 80
    };
    rumdl = {
      enable = true;
      entry = lib.mkForce "${pkgs.rumdl}/bin/rumdl fmt"; # the hook only lints
    };
    prettier = {
      enable = true; # conform: prettierd; yaml only (lazy-lock.json is lazy's)
      files = "\\.ya?ml$";
    };
  };

  enterShell = ''
    nvim --version | head -1
  '';

  enterTest = ''
    nvim --headless +'lua io.write(tostring(vim.version()))' +qa | grep -E '^0\.1[3-9]\.'
  '';
}
