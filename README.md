## What is this?

A collection of system settings and installations, maintained using [dotbot](https://github.com/anishathalye/dotbot)

## Install instructions

```sh
# install apple developer tools
$ xcode-select --install

# clone this repo
$ git clone --recursive https://github.com/voelzmo/dotfiles.git ~/workspace/dotfiles
$ cd ~/workspace/dotfiles

# installs homebrew, links the configs (incl. voelzmo/k9s-plugins), apps (brew bundle),
# ruby/node (mise) and kubectl/gcloud plugins. Safe to re-run.
$ ./install
```

### Private additions

Work-internal settings live in a separate private repository. If it is cloned to `~/workspace/dotfiles-private`,
`./install` runs its `install.conf.yaml` as well.

The pre-push hook (`githooks/pre-push`, enabled by `./install`) rejects pushes that add content matching the
patterns in that repository's `public-denylist.txt`, and refuses to push unchecked if the repository is missing.

### Umlauts with option key layout

See https://hci.rwth-aachen.de/usgermankeyboard

`./install` installs the layout (checksum-verified, asks for your password once). Then log out and in, and add it
under System Settings > Keyboard > Input Sources. Optionally use it in the login window, too:

```sh
$ ./install-keyboard-layout.sh --login-window
```

### Neovim (LazyVim)

`nvim/` is a [LazyVim](https://www.lazyvim.org) config, linked to `~/.config/nvim`. Plugins install on the first
start, language servers when you open a matching file; `:checkhealth` shows what's missing. Language extras live in
`nvim/lazyvim.json` (toggle with `:LazyExtras`). Icons need "FiraCode Nerd Font" in the iTerm profile.

Neovim and iTerm both use Modus Operandi Tinted. Import `iterm/modus_operandi_tinted.itermcolors` under iTerm
Settings > Profiles > Colors > Color Presets... > Import..., then select it.

### Desktops (Spaces)

`macos-defaults.sh` fixes the desktop order and maps Ctrl+1–4 to desktops 1–4; Rectangle arranges windows within
them. macOS can't script the rest:

1. Create four desktops in Mission Control (Ctrl+Up, click `+`).
2. Assign apps: open each on its desktop, then Dock icon > Options > Assign To: This Desktop. This is per app, so two
   desktops with a browser each need two different browsers.
3. Optional: System Settings > Accessibility > Motion > Reduce motion fades instead of sliding.

## Backup Instructions

```sh
# homebrew: review the diff, brew also dumps transitive dependencies — remove those
$ brew bundle dump --force

$ kubectl krew list > kubectl-krew-plugins.txt

# neovim: ':Lazy update' (<leader>l, U) bumps nvim/lazy-lock.json, commit it afterwards
# rectangle: export settings from the menu to RectangleConfig.json
# iterm2: writes back to com.googlecode.iterm2.plist directly (see Settings > General > Settings), review the diff.
#   Don't use "Export All Settings and Data": it includes the AI chat database and keychain entries.
```

## Claude sandbox

`claude-sandbox` runs Claude Code without permission prompts in a container (colima + `devcontainer` CLI), on a
separate clone at `~/workspace/sandbox/<repo>`. Pushing and anything else needing credentials stays on the Mac.

```sh
$ claude-sandbox --issue 1234 [<repo>]          # writes the issue to .task.md and asks Claude to implement it
$ claude-sandbox [<repo>] [-- <claude args>]    # with a prompt, or interactively
$ claude-sandbox --rebuild                       # after changing allowed-domains, the gateway port or Claude's version

# review the commits, then re-create them signed (the container can't sign) and push as usual
$ git fetch ~/workspace/sandbox/<repo> <branch>:sandbox/<branch>
$ git log -p master..sandbox/<branch>
$ git switch -c <branch> sandbox/<branch> && git rebase --force-rebase --gpg-sign master
```

**The clone**: its `origin` is the local repo. Update it with `git -C ~/workspace/sandbox/<repo> pull`, or delete it for
a fresh one. From the Mac, only `git fetch` from it: everything but `.git/config` and `.git/hooks` is writable from the
container.

**Isolation**: the container sees only the clone and its own volumes (Claude sign-in, sessions, go caches) — no SSH
keys, kubeconfigs, tokens, docker socket or `~/.claude`. The firewall allows port 443 of the hosts in
`claude-sandbox/allowed-domains` only, pins their addresses in `/etc/hosts`, blocks DNS and telemetry, and checks itself
on each start (Claude doesn't start if a check fails). A missing host shows up as a failing name lookup: add it only if
it doesn't accept uploads without credentials.

**Gateway**: Claude uses the `env` block of `~/.claude/settings.json` (shell `ANTHROPIC_*` variables win). A `localhost`
gateway is rewritten to `host.docker.internal` and its port is let through; without `ANTHROPIC_BASE_URL` the Anthropic
hosts are allowed instead. Start the gateway first, and restart `claude-sandbox` after restarting the gateway.

**Limits**: not airtight — proxy.golang.org fetches any module from any host. The protection is that the only secret
inside is the gateway token, and nothing leaves without your review. Docker-based work (kind, local Gardener, e2e
tests) runs on the Mac.
