## What is this?

A collection of system settings and installations, maintained using [dotbot](https://github.com/anishathalye/dotbot)

## Install instructions

```sh
# install apple developer tools
$ xcode-select --install

# clone this repo
$ git clone --recursive https://github.com/voelzmo/dotfiles.git ~/workspace/dotfiles
$ cd ~/workspace/dotfiles

# install homebrew, clone voelzmo/k9s-plugins to ~/workspace and link the config files
# (including the k9s plugins), then install apps (brew bundle), ruby and node (mise) and the
# kubectl/gcloud plugins. Safe to re-run.
$ ./install
```

### Private additions

Work-internal settings live in a separate private repository. If it is cloned to `~/workspace/dotfiles-private`,
`./install` runs its `install.conf.yaml` as well.

The pre-push hook (`githooks/pre-push`, enabled by `./install`) rejects pushes that add content matching the
patterns in that repository's `public-denylist.txt`, and refuses to push unchecked if the repository is missing.

### Umlauts with option key layout

See https://hci.rwth-aachen.de/usgermankeyboard

`./install` downloads the layout (checksum-verified) and installs it to `/Library/Keyboard Layouts`,
which asks for your password on the first run. Two manual steps remain, because macOS only offers
the layout after a re-login:

1. Log out and in, then add the layout under System Settings > Keyboard > Input Sources.
2. Optionally make the login window use it as well:

```sh
$ ./install-keyboard-layout.sh --login-window
```

### Neovim (LazyVim)

`nvim/` is a [LazyVim](https://www.lazyvim.org) config, linked to `~/.config/nvim`. The first `nvim` start
installs the plugins, the language servers follow when you open a file of that language. `:checkhealth`
shows what is missing. Icons need a Nerd Font: select "FiraCode Nerd Font" in the iTerm profile.

Language extras are listed in `nvim/lazyvim.json`, toggle them with `:LazyExtras`.

The color scheme is Modus Operandi Tinted in both Neovim and iTerm (`nvim/lua/plugins/colorscheme.lua`).
`iterm/modus_operandi_tinted.itermcolors` comes from the same plugin's `extras/iterm`, so the two palettes match.
Import it in iTerm under Settings > Profiles > Colors > Color Presets... > Import..., then select it.

## Backup Instructions

```sh
# neovim: plugins are pinned in nvim/lazy-lock.json. ':Lazy update' (or <leader>l, then U) bumps them,
# commit the lockfile afterwards.
# backup homebrew packages. Review the diff afterwards: brew also dumps transitive
# dependencies as if you had picked them, remove those again.
$ brew bundle dump --force

# backup kubectl plugins
$ kubectl krew list > kubectl-krew-plugins.txt

# export Rectangle settings from menu to RectangleConfig.json

# iterm2 loads its settings from com.googlecode.iterm2.plist in this repo (macos-defaults.sh sets that up).
# Settings > General > Settings controls when it writes changes back. Review the diff before committing.
# Don't use "Export All Settings and Data" for this: it includes the AI chat database and keychain entries.
```

## OpenCode sandbox

`opencode-sandbox` runs opencode without permission prompts (only `git push` asks) inside
[srt](https://github.com/anthropics/sandbox-runtime), on a separate clone of a repository.

```sh
# once: sign in to GitHub Copilot for the sandbox (runs outside of srt), then check the sandbox
$ opencode-sandbox --login github-copilot
$ opencode-sandbox/check-sandbox

# clones the repo to ~/workspace/sandbox/<repo> on the first start, reuses that clone afterwards
$ opencode-sandbox [<repo>]

# bring the commits back into the real repo, and review them before running anything from them
$ git fetch ~/workspace/sandbox/<repo> <branch>:sandbox/<branch>
$ git log -p master..sandbox/<branch>
```

The clone's `origin` is the local repo: update the clone with `git -C ~/workspace/sandbox/<repo> pull`, or delete it
to get a fresh one.

In the sandbox, opencode and everything it starts can only read the clone and the go/mise/git files listed in
`srt-settings.json`, write to the clone, the go caches and its state, and reach the listed domains (go and npm
registries, the Copilot API) plus `localhost`. No `.env` files, MCP servers, docker or other GitHub access. The config
is generated from the global one on each start; sessions and sign-ins live in `~/.local/state/opencode-sandbox`. srt
protects the clone's git hooks and config, but not `.envrc`, `.opencode/` or `Makefile`s, hence the review.

Run `opencode-sandbox/check-sandbox` again after changing `srt-settings.json`.

### Updating srt

srt is pinned in `mise-config.toml`: it is a research preview, and its settings format can change between versions.

```sh
$ mise latest npm:@anthropic-ai/sandbox-runtime   # the newest version
# read its release notes (https://github.com/anthropics/sandbox-runtime/releases), bump the version in mise-config.toml
$ mise install
$ opencode-sandbox/check-sandbox
```

opencode isn't pinned, brew updates it. That doesn't change the sandbox's limits, but a new version may need domains
that aren't allowed. If something stops working in the sandbox, `opencode-sandbox <repo> --print-logs` shows what is
blocked.
