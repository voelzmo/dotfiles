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

`opencode-sandbox [<repo>]` runs opencode without permission prompts (except for `git push`) inside
[srt](https://github.com/anthropics/sandbox-runtime), on a clone in `~/workspace/sandbox/<repo>`. srt applies
`opencode-sandbox/srt-settings.json` to opencode and everything it starts:

- reads: nothing below `~` except the clone, the sandbox state and the go/mise/git files listed there. `.env` files stay hidden.
- writes: only the clone, the sandbox state, the go caches and srt's temp directory.
- network: only the domains listed there, plus `localhost` (opencode talks to its own server and to the local model proxy that way).

The opencode config is generated on each start from the global one: same providers and policies, the permissions from
`opencode-overrides.json`, and no MCP servers. The regular sign-ins are not available in the sandbox: it has its own
database. Sign in for the sandbox with `opencode-sandbox --login github-copilot`, which runs outside of srt (the device
flow needs github.com). The sandbox then reaches the Copilot API, with a token that can only read the GitHub profile.
`opencode/cli.json` and `opencode/themes/` are copied in, so the sandbox looks the same.

Bring changes back by fetching from the clone, then review them before running anything from them on the host:

```sh
$ git fetch ~/workspace/sandbox/<repo> <branch>:sandbox/<branch>
```

srt protects the clone's git hooks and config, but not e.g. `.envrc`, `.opencode/` or `Makefile`s.

After changing `srt-settings.json` or bumping srt in `mise-config.toml`, run `opencode-sandbox/check-sandbox`: it tries
to get past the sandbox (home directory, keychain, git credentials, the unsandboxed opencode service, network) and
checks that opencode's shell tool runs inside it.
