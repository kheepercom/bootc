# forgejo easy

[forgejo](../) that configures itself on first boot: no domain name, database or config file needed.

[Tags](https://kheeper.com/bootc/forgejo/easy)

`us.kheeper.com/bootc/forgejo/easy` and `eu.kheeper.com/bootc/forgejo/easy`, tagged like forgejo.

This image is intended for getting started quickly until you have your own domain or your own opinions on how to operate Forgejo.

## Quick Start

`us.kheeper.com/bootc/gh/<user>/forgejo/easy:17` adds an admin user with the keys from `https://github.com/<user>.keys`.

Generate a script from https://kheeper.com/bootc-quickstart to launch on GCP, AWS or bare metal.
For example, launching an instance on GCP looks like this, with your GitHub username in place of `<user>`.

```sh
gcloud compute instances create forgejo-easy \
  --image-project kheeper --image-family bootc-quickstart \
  --machine-type c4-standard-2 \
  --boot-disk-size 20GB \
  --tags forgejo \
  --metadata 'bootc-image=us.kheeper.com/bootc/gh/<user>/forgejo/easy:17'

gcloud compute firewall-rules create forgejo --target-tags forgejo \
  --allow tcp:80,tcp:443
```

Once it's up, `ssh admin@<IP>`, get the password for Forgejo's `root` user and log in at `https://<IP>`, where you'll be asked to change it:

```sh
sudo systemd-creds decrypt /etc/credstore.encrypted/forgejo.root_password -
```

Clone over SSH with `git clone git@<IP>:<owner>/<repo>.git` once you've added a key to your Forgejo account.

## How it works

On first boot, if `/etc/forgejo/app.ini` doesn't exist, `forgejo-easy.service` looks up the host's public IPv4 address with ifconfig.co, creates a `forgejo` database in the local PostgreSQL, writes a config with registration disabled that reads its secrets from [systemd credentials](../README.md#notes), creates the `root` admin, and has Caddy serve `https://<IP>` with a Let's Encrypt IP certificate in `/etc/caddy/Caddyfile.d/forgejo.caddyfile`.

Let's Encrypt IP certificates last 6 days, and Caddy renews them in place without restarting Forgejo.

Edit `/etc/forgejo/app.ini` freely; it's never rewritten.
