# flatpaks

Unofficial Flatpak of [Claude Desktop](https://code.claude.com/docs/en/desktop), published as a
GPG-signed Flatpak remote for `x86_64` and `aarch64`.

This project is not affiliated with Anthropic. It hosts no Anthropic binaries: the package downloads
the official `.deb` from Anthropic when you install it (an `extra-data` source, pinned by checksum) and
unpacks it on your machine.

## Install

The runtime comes from Flathub. Add both remotes in the same scope, here for the current user:

```bash
flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
flatpak remote-add --user --if-not-exists flatpaks https://dsev001.github.io/flatpaks/index.flatpakrepo
flatpak install --user flatpaks ai.claude.desktop
```

### Coming from francoism90/flatpaks

The app ID and the remote name are the same. Replace the remote and update. The app, its data and your
login stay.

```bash
flatpak remote-delete --user --force flatpaks
flatpak remote-add --user flatpaks https://dsev001.github.io/flatpaks/index.flatpakrepo
flatpak update --user ai.claude.desktop
```

## Security

For Claude Code the sandbox is open in practice. The package has access to your home directory
(`--filesystem=home`) and may start programs on the host (`--talk-name=org.freedesktop.Flatpak`). This is
intended: Claude Code needs your shell, `git` and the tools of your projects. Do not install this
package if you want to isolate Claude Code from your system.

The manifest explains every permission:
[`ai.claude.desktop.yml`](src/ai.claude.desktop/ai.claude.desktop.yml).

## What works

- Chat
- Claude Code: terminal, shell commands and `git` run on the host

Cowork does not work. It needs QEMU, UEFI firmware and access to `/dev/kvm`, and the package contains
none of them.

## Updates

A workflow looks for a new `.deb` every day and opens a pull request. It merges on its own when the
builds for both architectures pass. Each build installs the package and checks that the app was
unpacked. Nobody looks at the app itself before an update is published.

The remote holds only the newest version. To go back, revert the update commit with `git revert`. CI then
publishes the old version, as long as Anthropic still hosts its `.deb`.

## Problems

Open an [issue](https://github.com/dsev001/flatpaks/issues). If updates stall, a watchdog opens an issue
named "Watchdog: updates stalled" and closes it when everything works again.

## Build locally

```bash
flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
flatpak-builder --user --install --force-clean --install-deps-from=flathub --default-branch=stable \
    build src/ai.claude.desktop/ai.claude.desktop.yml
```

## Run your own copy

Owner and repository name come from `GITHUB_REPOSITORY`, so the workflows run in a fork without changes.
Only the links in this file and in the metainfo file point here.

1. Create a signing key in a throwaway directory. It has no passphrase and does not expire.

   ```bash
   export GNUPGHOME="$(mktemp -d)"
   gpg --batch --gen-key <<KEY
   %no-protection
   Key-Type: RSA
   Key-Length: 4096
   Name-Real: Unofficial Flatpaks
   Expire-Date: 0
   %commit
   KEY
   gpg --armor --export-secret-keys | gh secret set GPG_PRIVATE_KEY --repo <owner>/flatpaks
   gpgconf --kill all
   rm -rf "$GNUPGHOME"
   unset GNUPGHOME
   ```

   Set `GPG_PASSPHRASE` too if you use a key with a passphrase. If you lose the key, create a new one.
   Every client then has to add the remote again.
2. Create a GitHub App without a webhook and install it only on this repository. Repository permissions,
   all read and write: Actions, Contents, Issues, Pull requests, Workflows.
3. Store the app ID as `APP_ID` and a private key of the app as `APP_PRIVATE_KEY`. Both are needed twice,
   as Actions secrets and as Dependabot secrets.
4. Create the repository variable `BOT_LOGIN` with the login of the app's bot user, `<app-slug>[bot]`.
5. Settings, Pages: set the source to "GitHub Actions".
6. Settings, General: turn on "Allow auto-merge" and allow only squash merging.
7. Create a ruleset for `main`: require a pull request, and require the status checks `Build (x86_64)` and
   `Build (aarch64)`. Without the ruleset, updates merge without waiting for the builds.
8. In a fork, enable the workflows on the Actions tab.

## Credits

This package builds on [francoism90/flatpaks](https://github.com/francoism90/flatpaks), which published
Claude Desktop as a Flatpak until November 2026. These parts come from there:

| Part | Purpose | Changes here |
|---|---|---|
| `ai.claude.desktop.yml` | Build recipe and permissions | `host-spawn` as a release binary instead of a Go build |
| `claude-desktop.sh` | Starts the app and points Claude Code to the host shell | none |
| `host-shell.sh`, `host-bash.sh` | Run the terminal and shell commands on the host | none |
| `host-git.sh` | Runs `git` on the host | passes on all `GIT_*` variables, which worktrees need |
| Desktop file, metainfo, icons | Menu entry and app details | links and release list |
| `flatpaks.yml`, `update-checker.yml`, `make-site.sh` | Build, sign, publish, look for updates | second architecture, smoke test, app token |

The version lookup in `bin/bump-runtime` follows
[jennifgcrl/claude-desktop-flatpak](https://github.com/jennifgcrl/claude-desktop-flatpak).

## License

[MIT](LICENSE) for the packaging files. The copyright notice is the one from francoism90/flatpaks.
Claude Desktop is proprietary software of Anthropic PBC.
