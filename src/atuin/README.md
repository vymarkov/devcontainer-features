
# Atuin (atuin)

Installs Atuin, persists ~/.local/share/atuin across rebuilds, and optionally logs in/syncs on create from ATUIN_* env vars.

## Example Usage

```json
"features": {
    "ghcr.io/vymarkov/devcontainer-features/atuin:1": {}
}
```

## Options

| Options Id | Description | Type | Default Value |
|-----|-----|-----|-----|
| version | Atuin version to install (latest or X.Y.Z / vX.Y.Z). | string | latest |

## Requirements

This Feature installs Atuin with [`eget`](https://github.com/zyedidia/eget) from
[`atuinsh/atuin`](https://github.com/atuinsh/atuin) GitHub releases. It does
**not** install eget itself.

Add the community eget Feature to your `devcontainer.json`:

```jsonc
"features": {
    "ghcr.io/devcontainer-community/devcontainer-features/zyedidia-eget:1": {},
    "ghcr.io/vymarkov/devcontainer-features/atuin:1": {
        "version": "latest"
    }
}
```

## Persistence

A named volume (`atuin-data-${devcontainerId}`) is mounted at `/mnt/atuin-data`.
On container create, `~/.local/share/atuin` is symlinked to that mount so the
local history DB and session survive rebuilds.

## Auto login / sync (`onCreateCommand`)

When these environment variables are all set, the Feature logs in (if needed)
and runs `atuin sync`:

- `ATUIN_SYNC_ADDRESS`
- `ATUIN_USERNAME`
- `ATUIN_PASSWORD`
- `ATUIN_KEY`

Missing or incomplete vars only warn. An attempted login/sync that fails fails
container create.

## Shell integration

On create, `# atuin shell integration` + `eval "$(atuin init …)"` is appended
once to `~/.zshrc` and `~/.bashrc` when those files exist.


---

_Note: This file was auto-generated from the [devcontainer-feature.json](https://github.com/vymarkov/devcontainer-features/blob/main/src/atuin/devcontainer-feature.json).  Add additional notes to a `NOTES.md`._
