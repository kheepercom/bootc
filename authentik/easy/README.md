# authentik easy

[authentik](../) that configures itself on first boot: no domain name, database or config file needed.

[Tags](https://kheeper.com/bootc/authentik/easy)

`us.kheeper.com/bootc/authentik/easy` and `eu.kheeper.com/bootc/authentik/easy`, tagged like authentik.

This image is intended for getting started quickly until you have your own domain or your own opinions on how to operate authentik.

## Quick Start

`us.kheeper.com/bootc/gh/<user>/authentik/easy:2026.11` adds an admin user with the keys from `https://github.com/<user>.keys`.

Generate a script from https://kheeper.com/bootc-quickstart to launch on GCP, AWS or bare metal.
For example, launching an instance on GCP looks like this, with your GitHub username in place of `<user>`.

```sh
gcloud compute instances create authentik-easy \
  --image-project kheeper --image-family bootc-quickstart \
  --machine-type c4-standard-2 \
  --boot-disk-size 20GB \
  --tags authentik \
  --metadata 'bootc-image=us.kheeper.com/bootc/gh/<user>/authentik/easy:2026.11'

gcloud compute firewall-rules create authentik --target-tags authentik \
  --allow tcp:80,tcp:443
```

Once it's up, `ssh admin@<IP>`, get `akadmin`'s password and log in at `https://<IP>` as `akadmin`:

```sh
sudo systemd-creds decrypt /etc/credstore.encrypted/authentik.bootstrap_password -
```

## How it works

On first boot, if `/etc/authentik/authentik.env` doesn't exist, `authentik-easy.service` looks up the host's public IPv4 address with ifconfig.co, creates an `authentik` database in the local PostgreSQL, writes a config, and has Caddy serve `https://<IP>` with a Let's Encrypt IP certificate in `/etc/caddy/Caddyfile.d/authentik.caddyfile`.

It also makes `akadmin`'s password and an API token for it as credentials, `authentik.bootstrap_password` and `authentik.bootstrap_token` in `/etc/credstore.encrypted`, and passes them to authentik's first start, which is the only one that uses them: change the password, and delete the token in the admin interface if you don't use it.

Let's Encrypt IP certificates last 6 days, and Caddy renews them in place without restarting authentik.

Edit both files freely; they're never rewritten.
