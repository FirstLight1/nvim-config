# Neovim configuration

My Lua setup for navigating projects with Telescope and Harpoon, following definitions with LSP and reviewing Git changes. **Space** is the leader. See the [keymap reference](KEYMAPS.md).

## Try it in a separate profile

With a recent Neovim, Git and ripgrep installed, use a fresh profile name on Linux or macOS. This keeps your current config and plugin data separate.

```sh
git clone https://github.com/FirstLight1/nvim-config.git "${XDG_CONFIG_HOME:-$HOME/.config}/firstlight-nvim"
NVIM_APPNAME=firstlight-nvim nvim
```

First launch downloads lazy.nvim and plugins. Run `:Lazy` to inspect installation and `:checkhealth` for missing tools. Press Space, then `pf` to find files or `ps` to search text. Launch normally with `nvim` to return to your usual profile.

[init.lua](init.lua) bootstraps the plugin manager. [lua/firstlight](lua/firstlight) contains settings, mappings and plugin declarations. [after/plugin](after/plugin) sets up individual plugins. Claude shortcuts require a separately configured CLI and can send selected source or diffs to that service. Review [the mappings](KEYMAPS.md) before using them on private projects.
