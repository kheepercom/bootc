# rustfs easy

[rustfs](../) that configures itself on first boot: no domain name or config file needed.

[Tags](https://kheeper.com/bootc/rustfs/easy)

`us.kheeper.com/bootc/rustfs/easy` and `eu.kheeper.com/bootc/rustfs/easy`, tagged like rustfs.

This image is intended for getting started quickly until you have your own domain or your own opinions on how to operate RustFS.

## Quick Start

`us.kheeper.com/bootc/gh/<user>/rustfs/easy:1` adds an admin user with the keys from `https://github.com/<user>.keys`.

Generate a script from https://kheeper.com/bootc-quickstart to launch on GCP, AWS or bare metal.
For example, launching an instance on GCP looks like this, with your GitHub username in place of `<user>`.

```sh
gcloud compute instances create rustfs-easy \
  --image-project kheeper --image-family bootc-quickstart \
  --machine-type e2-medium \
  --boot-disk-size 100GB \
  --tags rustfs \
  --metadata 'bootc-image=us.kheeper.com/bootc/gh/<user>/rustfs/easy:1'

gcloud compute firewall-rules create rustfs --target-tags rustfs \
  --allow tcp:80,tcp:443
```

Once it's up, `ssh admin@<IP>` and get the secret key:

```sh
sudo systemd-creds decrypt /etc/credstore.encrypted/rustfs.secret_key -
```

Log in to the console at `https://<IP>/rustfs/console/` as `admin` with it, or point S3 clients at `https://<IP>` with access key `admin`, in region `us-east-1`.

## How it works

On first boot, if `/etc/rustfs/rustfs.env` doesn't exist, `rustfs-easy.service` looks up the host's public IPv4 address with ifconfig.co, writes a config with the access key `admin` and a random secret key, kept in `/etc/credstore.encrypted/rustfs.secret_key` and encrypted with the TPM where there is one, and has Caddy serve `https://<IP>` with a Let's Encrypt IP certificate in `/etc/caddy/Caddyfile.d/rustfs.caddyfile`.

Let's Encrypt IP certificates last 6 days, and Caddy renews them in place without restarting RustFS.

Edit both files freely; they're never rewritten.
