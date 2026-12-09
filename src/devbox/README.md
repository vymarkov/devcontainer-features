
# Devbox (devbox)

Installs the pinned Devbox launcher and pins the Devbox runtime version for the container user. Devbox needs Nix at runtime.

## Example Usage

```json
"features": {
    "ghcr.io/vymarkov/devcontainer-features/devbox:1": {}
}
```

## Options

| Options Id | Description | Type | Default Value |
|-----|-----|-----|-----|
| version | Devbox GitHub release tag without the leading 'v' (e.g. 0.23.0). Must be pinned; 'latest' is not supported. Used for both the launcher and the runtime version. | string | 0.23.0 |

## Runtime requirements

This Feature installs the Devbox **launcher** only. It does not install Nix and
it does not install a project (`devbox install`). Nix with flakes must be
available in the image at runtime.

## Pinned version

Since Devbox 0.19.0 the release binary is a launcher. On first run it chooses
the runtime version in this order:

1. `DEVBOX_USE_VERSION`
2. `$XDG_CACHE_HOME/devbox/current-version` (default `~/.cache/devbox/current-version`)
3. the latest release

The Feature writes `current-version` for root and for the container user(s)
reported by the CLI (`_REMOTE_USER`, `_CONTAINER_USER`, with a UID 1000
fallback), so the pinned version is used and no extra runtime download happens
when it matches the launcher version. If a user has `XDG_CACHE_HOME` set, the
launcher will look there instead; set `DEVBOX_USE_VERSION` for that user or
adjust `version`.

To change the version later, change the `version` option and rebuild. A project
`devbox.json` can pin `devbox_version` (with `on_mismatch: auto`), which
overrides the seeded default per project.

## Baking packages

The Feature installs as root and must not assume a username, so it does not run
`devbox install`. Run `devbox install` as the remote user (for example in
`postCreateCommand` or `onCreateCommand`) if you want the project baked into
the image.

## First run

The first `devbox` invocation may download the runtime binary if the pinned
version differs from the launcher version. Devbox verifies that download
against its own release checksums.


---

_Note: This file was auto-generated from the [devcontainer-feature.json](https://github.com/vymarkov/devcontainer-features/blob/main/src/devbox/devcontainer-feature.json).  Add additional notes to a `NOTES.md`._
