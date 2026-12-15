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

### Desktops (Spaces)

`macos-defaults.sh` keeps the desktops in a fixed order and maps Ctrl+1 to Ctrl+4 to desktop 1 to 4. Rectangle
arranges the windows within each desktop. macOS can't create desktops or assign apps to them from a script, so
these steps stay manual:

1. Create four desktops: open Mission Control (Ctrl+Up) and click `+`, e.g. for communication, coding, research and
   operations.
2. Assign each app to its desktop: open it there, then right-click its Dock icon > Options > Assign To: This Desktop.
   The assignment is per app, not per window: for two desktops with a browser each, use two different browsers.
3. Optionally make switching faster: System Settings > Accessibility > Motion > Reduce motion (search for "motion"),
   which fades instead of sliding.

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

## Claude sandbox

`claude-sandbox` runs Claude Code without permission prompts in a container (colima, via the `devcontainer` CLI), on a
separate clone of a repository. Its firewall only lets through the hosts in `claude-sandbox/allowed-domains` and the
gateway in `ANTHROPIC_BASE_URL`. Pushing to GitHub, and anything else that needs credentials, stays outside.

```sh
# clones the repo to ~/workspace/sandbox/<repo> on the first start, reuses that clone afterwards.
# --issue writes the issue to .task.md in the clone and asks Claude to implement it.
$ claude-sandbox --issue 1234 [<repo>]
# or start it with a prompt, or interactively
$ claude-sandbox [<repo>] [-- <claude args>]

# bring the commits back into the real repo, and review them before running anything from them
$ git fetch ~/workspace/sandbox/<repo> <branch>:sandbox/<branch>
$ git log -p master..sandbox/<branch>
# commits from the container aren't signed: re-create them signed, then push as usual
$ git switch -c <branch> sandbox/<branch> && git rebase --force-rebase --gpg-sign master
```

The clone's `origin` is the local repo: update it with `git -C ~/workspace/sandbox/<repo> pull`, or delete it to get a
fresh one. Only use `git fetch` on the clone from the Mac, don't run git in it: the clone's files and `.git` are
writable from the container, except for `.git/config` and `.git/hooks`.

The container sees nothing of the Mac except the clone and its own volumes for Claude's sign-in and sessions, the go
modules and build caches. No SSH keys, kubeconfigs, GitHub tokens, docker socket or `~/.claude`. Its firewall:

- allows only port 443 of the hosts in `allowed-domains`, plus the gateway's port on the Mac (`host.docker.internal`)
  if `ANTHROPIC_BASE_URL` points to `localhost`. Without `ANTHROPIC_BASE_URL`, it allows the Anthropic hosts instead.

Claude in the container uses the `env` block of `~/.claude/settings.json` (`ANTHROPIC_*` variables of the shell take
precedence), read on each start. A gateway on `localhost` may write its URL, API key, models and metrics endpoint there: their
`localhost` URLs are rewritten to `host.docker.internal`. Start the gateway before `claude-sandbox`, and start
`claude-sandbox` again after restarting the gateway. If the gateway isn't running, the firewall's check fails and
Claude doesn't start. Other settings in `~/.claude` don't reach the container.
- pins these hosts' addresses in `/etc/hosts` and blocks DNS: lookups of made-up names could carry data out, too.
- doesn't allow telemetry hosts. They accept data from anyone, see `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC`.
- checks itself on each start, and Claude doesn't start if a check fails.

It isn't airtight: proxy.golang.org fetches any module path it's asked for, from any host. What protects you is that
there are no secrets in the container except the gateway token, and that nothing leaves it without your review.
Things that need docker (kind, the local Gardener setup, e2e tests) don't work in the container: run them on the Mac.

`allowed-domains`, the gateway's port and the Claude Code version are baked into the image. After changing them, run
`claude-sandbox --rebuild`. A host that's missing shows up as a failing name lookup in the container: add it to
`allowed-domains` only if it doesn't accept uploads without credentials.
