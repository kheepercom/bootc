# lib

Pieces shared by the images, passed to their builds with `--build-context lib=lib`.

- `caddy/install` adds Fedora's Caddy as the HTTPS front for an app on localhost, with sites in `/etc/caddy/Caddyfile.d` and an `ip-cert` snippet for a Let's Encrypt certificate for the host's public IP.
- `ipcert/install` adds lego and `ip-cert.service`, which gets and renews a Let's Encrypt certificate for the host's public IPv4 address, for services Caddy can't front. Each image provides `/usr/libexec/ip-cert-deploy` to install the certificate for its service.
- `postgresql/install` adds Fedora's PostgreSQL, initialized on first boot for local use.
- `disk/install` adds `/usr/libexec/spare-disk`, which gives a directory its own filesystem on a blank NVMe disk, if the host has one.
- `kheeper/install` makes an app's `kheeper` variant: Kheeper upgrades it to each release in place of `bootc-fetch-apply-updates`, and its config's `admin.authorized_keys` log in over SSH as `admin`, a passwordless sudoer.
- `mcp/install` gives a `kheeper` variant an MCP server for its tools, which Kheeper's MCP reaches through `kheeper-mcp-relay` once the config's `mcp.enabled` is on. Each tool is a descriptor in `/usr/share/kheeper/mcp/tools.d/<name>.json` and a program, `/usr/libexec/kheeper/mcp.d/<name>`, that reads its arguments as JSON on stdin and writes a JSON object; copy them in before running it, as it lists them in `tools.json`. Tools run as `kheeper-mcp`, which polkit lets start `kheeper-mcp-*.service` units for privileged actions.
