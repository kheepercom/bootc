# forgejo

[Forgejo](https://forgejo.org) operating system image on a [minimal Fedora server](../server).

[Tags](https://kheeper.com/bootc/forgejo)

## Launch

Follow the steps in our [derive repo](https://github.com/kheepercom/derive) to add a login user and launch this image on your preferred cloud or bare metal platform.

Forgejo will not start until `/etc/forgejo/app.ini` exists, and [Caddy](https://caddyserver.com) serves it over HTTPS once you add a site for it in `/etc/caddy/Caddyfile.d/forgejo.caddyfile`.
Either add both to your derived image or SSH in after boot to write them (and then run `sudo systemctl start forgejo` and `sudo systemctl restart caddy`).

```Containerfile
FROM us.kheeper.com/bootc/forgejo:17

COPY app.ini /etc/forgejo/app.ini
COPY forgejo.caddyfile /etc/caddy/Caddyfile.d/forgejo.caddyfile

# Add a user with an SSH authorized key, etc...
```

Forgejo needs a PostgreSQL database:

```ini
[server]
DOMAIN = git.example.com
ROOT_URL = https://git.example.com/
HTTP_ADDR = 127.0.0.1
HTTP_PORT = 3000
LFS_JWT_SECRET_URI = file:///run/credentials/forgejo.service/forgejo.lfs_jwt_secret

[database]
DB_TYPE = postgres
HOST = db.example.com:5432
NAME = forgejo
USER = forgejo
PASSWD = <password>
SSL_MODE = verify-full

[security]
INSTALL_LOCK = true
SECRET_KEY_URI = file:///run/credentials/forgejo.service/forgejo.secret_key
INTERNAL_TOKEN_URI = file:///run/credentials/forgejo.service/forgejo.internal_token

[oauth2]
JWT_SECRET_URI = file:///run/credentials/forgejo.service/forgejo.jwt_secret
JWT_SIGNING_PRIVATE_KEY_FILE = /run/credentials/forgejo.service/forgejo.jwt_key

[actions]
ID_TOKEN_SIGNING_PRIVATE_KEY_FILE = /run/credentials/forgejo.service/forgejo.id_token_key
```

```caddy
git.example.com {
	reverse_proxy 127.0.0.1:3000
}
```

Caddy gets and renews a Let's Encrypt certificate for the domain once its DNS points at the host.

See Forgejo's [config cheat sheet](https://forgejo.org/docs/latest/admin/config-cheat-sheet/) for everything else.
Create the first admin with `sudo -u git forgejo --config /etc/forgejo/app.ini admin user create --admin ...`.

## Alternative Quick Start

As a quicker alternative to deriving an image, you can use a special image name to inject an admin user with your GitHub authorized_keys: `us.kheeper.com/bootc/gh/<user>/forgejo:17`.

That injects the keys from `https://github.com/<user>.keys` into the image on pull.
The image can be pulled without credentials.

Generate a script from https://kheeper.com/bootc-quickstart to launch on GCP, AWS or bare metal.
For example, launching an instance on GCP looks like this, with your GitHub username in place of `<user>`.

```sh
gcloud compute instances create my-forgejo-server \
  --image-project kheeper --image-family bootc-quickstart \
  --machine-type c4-standard-2 \
  --boot-disk-size 20GB \
  --tags forgejo \
  --metadata 'bootc-image=us.kheeper.com/bootc/gh/<user>/forgejo:17'

gcloud compute firewall-rules create forgejo --target-tags forgejo \
  --allow tcp:80,tcp:443
```

Then you can `ssh admin@<IP>`, write both files, and run `sudo systemctl start forgejo` and `sudo systemctl restart caddy`.

Run Actions jobs on [forgejo/runner](runner).

No domain name or database? [forgejo/easy](easy) configures itself for `https://<IP>` with a local PostgreSQL and a Let's Encrypt IP certificate.

## Notes

The image includes the official release binary (checksum pinned) and git, and runs Forgejo as the `git` user behind Fedora's Caddy.

Git over SSH goes through the host's sshd on port 22, alongside your own logins: Forgejo keeps `/var/lib/forgejo/.ssh/authorized_keys` up to date, so leave `START_SSH_SERVER` off.

State lives in `/var/lib/forgejo`.
`forgejo-credentials.service` makes Forgejo's secrets and signing keys once, as [systemd credentials](https://systemd.io/CREDENTIALS/) in `/etc/credstore.encrypted`, encrypted with the TPM where there is one, so they're never on disk in plain text.
The config above reads them from where `forgejo.service` loads them; leave any of those lines out and Forgejo makes its own, saving secrets into `/etc/forgejo/app.ini`, which then keeps later images' `app.ini` from replacing it, and keys under `/var/lib/forgejo/data`.
The `forgejo` CLI can only read them while Forgejo is running.

A backup can't be restored on another server without the credentials, which only this one can decrypt.
Keep a copy of each somewhere else, and encrypt it again on the new server:

```sh
sudo systemd-creds decrypt --name=forgejo.secret_key /etc/credstore.encrypted/forgejo.secret_key
sudo systemd-creds encrypt --name=forgejo.secret_key - /etc/credstore.encrypted/forgejo.secret_key
```

Do the same for `forgejo.internal_token`, `forgejo.jwt_secret`, `forgejo.lfs_jwt_secret`, `forgejo.jwt_key` and `forgejo.id_token_key`.
Without `forgejo.secret_key`, Actions secrets and two-factor logins can't be decrypted.

The firewall opens 80/tcp (Let's Encrypt HTTP-01 and redirects) and 443/tcp.
