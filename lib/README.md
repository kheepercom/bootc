# lib

Pieces shared by the images, passed to their builds with `--build-context lib=lib`.

- `caddy/install` adds Fedora's Caddy as the HTTPS front for an app on localhost, with sites in `/etc/caddy/Caddyfile.d` and an `ip-cert` snippet for a Let's Encrypt certificate for the host's public IP.
- `ipcert/install` adds lego and `ip-cert.service`, which gets and renews a Let's Encrypt certificate for the host's public IPv4 address, for services Caddy can't front. Each image provides `/usr/libexec/ip-cert-deploy` to install the certificate for its service.
- `postgresql/install` adds Fedora's PostgreSQL, initialized on first boot for local use.
- `kheeper/install` makes an app's `kheeper` variant: Kheeper upgrades it to each release in place of `bootc-fetch-apply-updates`, and its config's `admin.authorized_keys` log in over SSH as `admin`, a passwordless sudoer.
