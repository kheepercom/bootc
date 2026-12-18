# vaultwarden easy

[vaultwarden](../) that configures itself on first boot: no domain name and no config file needed.

[Tags](https://kheeper.com/bootc/vaultwarden/easy)

`us.kheeper.com/bootc/vaultwarden/easy` and `eu.kheeper.com/bootc/vaultwarden/easy`, tagged like vaultwarden.

This image is intended for getting started quickly until you have your own domain or your own opinions on how to operate Vaultwarden.

## Quick Start

`us.kheeper.com/bootc/gh/<user>/vaultwarden/easy:1` adds an admin user with the keys from `https://github.com/<user>.keys`.

Generate a script from https://kheeper.com/bootc-quickstart to launch on GCP, AWS or bare metal.
For example, launching an instance on GCP looks like this, with your GitHub username in place of `<user>`.

```sh
gcloud compute instances create vaultwarden-easy \
  --image-project kheeper --image-family bootc-quickstart \
  --machine-type e2-small \
  --boot-disk-size 20GB \
  --tags vaultwarden \
  --metadata 'bootc-image=us.kheeper.com/bootc/gh/<user>/vaultwarden/easy:1'

gcloud compute firewall-rules create vaultwarden --target-tags vaultwarden \
  --allow tcp:80,tcp:443
```

Signups are closed, so once it's up, `ssh admin@<IP>`, get the admin token and log in at `https://<IP>/admin`:

```sh
sudo systemd-creds decrypt /etc/credstore.encrypted/vaultwarden.admin_token -
```

Invite your email address under Users, then create your account with it at `https://<IP>` and point Bitwarden's apps at `https://<IP>` as a self-hosted server.
Without SMTP, invitations send no email; the invited address can sign up right away.

## How it works

On first boot, if `/etc/vaultwarden/vaultwarden.env` doesn't exist, `vaultwarden-easy.service` looks up the host's public IPv4 address with ifconfig.co and writes:

- `/etc/caddy/Caddyfile.d/vaultwarden.caddyfile`, having Caddy serve `https://<IP>` with a Let's Encrypt IP certificate.
- `/etc/vaultwarden/vaultwarden.env`, with signups closed and an Argon2id hash of a random admin token, which it keeps encrypted, with the TPM where there is one, in `/etc/credstore.encrypted/vaultwarden.admin_token`.

Let's Encrypt IP certificates last 6 days, and Caddy renews them in place without restarting Vaultwarden.

Edit both files freely; they're never rewritten. Delete the token's credential once you've saved the token somewhere safe.
