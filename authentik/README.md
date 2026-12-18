# authentik

[authentik](https://goauthentik.io) operating system image on a [minimal Fedora server](../server).

[Tags](https://kheeper.com/bootc/authentik)

## Launch

Follow the steps in our [derive repo](https://github.com/kheepercom/derive) to add a login user and launch this image on your preferred cloud or bare metal platform.

authentik will not start until `/etc/authentik/authentik.env` exists, and [Caddy](https://caddyserver.com) serves it over HTTPS once you add a site for it in `/etc/caddy/Caddyfile.d/authentik.caddyfile`.
Either add both to your derived image or SSH in after boot to write them (and then run `sudo systemctl start authentik-server authentik-worker` and `sudo systemctl restart caddy`).

```Containerfile
FROM us.kheeper.com/bootc/authentik:2026.11

COPY --chmod=0600 authentik.env /etc/authentik/authentik.env
COPY authentik.caddyfile /etc/caddy/Caddyfile.d/authentik.caddyfile

# Add a user with an SSH authorized key, etc...
```

authentik needs a PostgreSQL database:

```sh
AUTHENTIK_WEB__BASE_URL=https://auth.example.com
AUTHENTIK_POSTGRESQL__HOST=db.example.com
AUTHENTIK_POSTGRESQL__NAME=authentik
AUTHENTIK_POSTGRESQL__USER=authentik
AUTHENTIK_POSTGRESQL__PASSWORD=<password>
AUTHENTIK_POSTGRESQL__SSLMODE=verify-full
AUTHENTIK_BOOTSTRAP_PASSWORD=<password>
```

```caddy
auth.example.com {
	reverse_proxy 127.0.0.1:9000
}
```

Caddy gets and renews a Let's Encrypt certificate for the domain once its DNS points at the host.

`AUTHENTIK_BOOTSTRAP_PASSWORD` sets the password of the `akadmin` user on first start; log in at `https://auth.example.com` with it. authentik only uses it then, so remove it from the file afterwards.
Without it, anyone who reaches `/if/flow/initial-setup/` first gets to set it.
`authentik-credentials.service` makes the secret key, which sessions and signed tokens depend on, on first boot, as a credential in `/etc/credstore.encrypted/authentik.secret_key`, encrypted with the TPM where there is one.
Containers can't load credentials, so on each boot it decrypts the key into `/run/authentik/secrets`, which is only in memory, and both containers mount that.
The key only decrypts on this server: keep a copy elsewhere, from `sudo systemd-creds decrypt /etc/credstore.encrypted/authentik.secret_key -`, to restore a backup on another one.
See authentik's [configuration](https://docs.goauthentik.io/install-config/configuration/) for everything else.

## Alternative Quick Start

As a quicker alternative to deriving an image, you can use a special image name to inject an admin user with your GitHub authorized_keys: `us.kheeper.com/bootc/gh/<user>/authentik:2026.11`.

That injects the keys from `https://github.com/<user>.keys` into the image on pull.
The image can be pulled without credentials.

Generate a script from https://kheeper.com/bootc-quickstart to launch on GCP, AWS or bare metal.
For example, launching an instance on GCP looks like this, with your GitHub username in place of `<user>`.

```sh
gcloud compute instances create my-authentik-server \
  --image-project kheeper --image-family bootc-quickstart \
  --machine-type c4-standard-2 \
  --boot-disk-size 20GB \
  --tags authentik \
  --metadata 'bootc-image=us.kheeper.com/bootc/gh/<user>/authentik:2026.11'

gcloud compute firewall-rules create authentik --target-tags authentik \
  --allow tcp:80,tcp:443
```

Then you can `ssh admin@<IP>`, write both files, and run `sudo systemctl start authentik-server authentik-worker` and `sudo systemctl restart caddy`.

No domain name or database? [authentik/easy](easy) configures itself for `https://<IP>` with a local PostgreSQL and a Let's Encrypt IP certificate.

## Notes

The image runs upstream's container (pinned by digest) twice with host networking, as `authentik-server` and `authentik-worker`, listening only on 127.0.0.1: the server on 9000 behind Fedora's Caddy, and both with metrics on 9300 and 9301 (not opened). It is a [logically bound image](https://bootc-dev.github.io/bootc/logically-bound-images.html), so bootc pulls it before rebooting into an update.

authentik supports upgrading one release at a time; the image follows each release, so keep hosts on its moving `2026.11`-style tag rather than jumping several releases at once.

Uploaded files live in `/var/lib/authentik`, mounted at `/data` in both containers and owned by the containers' uid 1000.

The firewall opens 80/tcp (Let's Encrypt HTTP-01 and redirects) and 443/tcp.
