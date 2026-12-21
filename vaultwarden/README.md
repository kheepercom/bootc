# vaultwarden

[Vaultwarden](https://github.com/dani-garcia/vaultwarden) operating system image on a [minimal Fedora server](../server). Vaultwarden is a lightweight server compatible with the Bitwarden password manager's apps and browser extensions.

[Tags](https://kheeper.com/bootc/vaultwarden)

## Launch

Follow the steps in our [derive repo](https://github.com/kheepercom/derive) to add a login user and launch this image on your preferred cloud or bare metal platform.

Vaultwarden will not start until `/etc/vaultwarden/vaultwarden.env` exists, and [Caddy](https://caddyserver.com) serves it over HTTPS once you add a site for it in `/etc/caddy/Caddyfile.d/vaultwarden.caddyfile`.
Either add both to your derived image or SSH in after boot to write them (and then run `sudo systemctl start vaultwarden` and `sudo systemctl restart caddy`).

```Containerfile
FROM us.kheeper.com/bootc/vaultwarden:1

COPY vaultwarden.env /etc/vaultwarden/vaultwarden.env
COPY vaultwarden.caddyfile /etc/caddy/Caddyfile.d/vaultwarden.caddyfile

# Add a user with an SSH authorized key, etc...
```

```sh
DOMAIN=https://vault.example.com
SIGNUPS_ALLOWED=false
ADMIN_TOKEN='<Argon2id hash>'
```

```caddy
vault.example.com {
	reverse_proxy 127.0.0.1:8000
}
```

Caddy gets and renews a Let's Encrypt certificate for the domain once its DNS points at the host.

`ADMIN_TOKEN` turns on the admin page at `/admin`, where you invite users while signups are closed.
Hash your token with `vaultwarden hash` and keep the single quotes, which stop systemd expanding the `$` signs in the hash.

See upstream's [.env.template](https://github.com/dani-garcia/vaultwarden/blob/1.38.0/.env.template) for everything else, such as SMTP for invitations and two-factor email.

## Alternative Quick Start

As a quicker alternative to deriving an image, you can use a special image name to inject an admin user with your GitHub authorized_keys: `us.kheeper.com/bootc/gh/<user>/vaultwarden:1`.

That injects the keys from `https://github.com/<user>.keys` into the image on pull.
The image can be pulled without credentials.

Generate a script from https://kheeper.com/bootc-quickstart to launch on GCP, AWS or bare metal.
For example, launching an instance on GCP looks like this, with your GitHub username in place of `<user>`.

```sh
gcloud compute instances create my-vaultwarden-server \
  --image-project kheeper --image-family bootc-quickstart \
  --machine-type e2-small \
  --boot-disk-size 20GB \
  --tags vaultwarden \
  --metadata 'bootc-image=us.kheeper.com/bootc/gh/<user>/vaultwarden:1'

gcloud compute firewall-rules create vaultwarden --target-tags vaultwarden \
  --allow tcp:80,tcp:443
```

Then you can `ssh admin@<IP>`, write both files, run `sudo systemctl start vaultwarden` and `sudo systemctl restart caddy`.

No domain name? [vaultwarden/easy](easy) configures itself for `https://<IP>` with a Let's Encrypt IP certificate.

## Notes

The image includes upstream's static binary and web vault, copied from its Alpine container image (pinned by digest), run with a `DynamicUser` on 127.0.0.1:8000 behind Fedora's Caddy.

State lives in `/var/lib/vaultwarden`, a symlink systemd manages into `/var/lib/private`: the SQLite database and attachments. Back it up.

`vaultwarden-credentials.service` makes the key that signs logins once, as a [systemd credential](https://systemd.io/CREDENTIALS/) in `/etc/credstore.encrypted/vaultwarden.rsa_key.pem`, encrypted with the TPM where there is one.
It only decrypts on this server, so keep a copy elsewhere, from `sudo systemd-creds decrypt /etc/credstore.encrypted/vaultwarden.rsa_key.pem -`, and encrypt it again to restore a backup on another one. Without it, everyone just logs in again.

`/etc/vaultwarden` is readable only by root.

The firewall opens 80/tcp (Let's Encrypt HTTP-01 and redirects) and 443/tcp.
