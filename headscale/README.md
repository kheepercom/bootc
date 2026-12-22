# headscale

[Headscale](https://headscale.net) operating system image on a [minimal Fedora server](../server).

[Tags](https://kheeper.com/bootc/headscale)

## Launch

Follow the steps in our [derive repo](https://github.com/kheepercom/derive) to add a login user and launch this image on your preferred cloud or bare metal platform.

Headscale will not start until `/etc/headscale/config.yaml` exists, and [Caddy](https://caddyserver.com) serves it over HTTPS once you add a site for it in `/etc/caddy/Caddyfile.d/headscale.caddyfile`.
Either add both to your derived image or SSH in after boot to write them (and then run `sudo systemctl start headscale` and `sudo systemctl restart caddy`).

```Containerfile
FROM us.kheeper.com/bootc/headscale:0.29

COPY config.yaml /etc/headscale/config.yaml
COPY headscale.caddyfile /etc/caddy/Caddyfile.d/headscale.caddyfile

# Add a user with an SSH authorized key, etc...
```

Start from upstream's [config-example.yaml](https://github.com/juanfont/headscale/blob/v0.29.9/config-example.yaml) and set at least these, leaving TLS to Caddy:

```yaml
server_url: https://headscale.example.com
listen_addr: 127.0.0.1:8080
trusted_proxies:
  - 127.0.0.1/32
  - ::1/128
noise:
  private_key_path: /run/credentials/headscale.service/headscale.noise_private_key
derp:
  server:
    private_key_path: /run/credentials/headscale.service/headscale.derp_private_key
```

`headscale-credentials.service` makes those two keys on first boot, encrypted with the TPM where there is one, in `/etc/credstore.encrypted`.
They only decrypt on that host, so keep copies elsewhere, from `sudo systemd-creds decrypt /etc/credstore.encrypted/<name> -`, to restore a backup on another one.

```caddy
headscale.example.com {
	reverse_proxy 127.0.0.1:8080
}
```

Caddy gets and renews a Let's Encrypt certificate for the domain once its DNS points at the host.

## Alternative Quick Start

As a quicker alternative to deriving an image, you can use a special image name to inject an admin user with your GitHub authorized_keys: `us.kheeper.com/bootc/gh/<user>/headscale:0`.

That injects the keys from `https://github.com/<user>.keys` into the image on pull.
The image can be pulled without credentials.

Generate a script from https://kheeper.com/bootc-quickstart to launch on GCP, AWS or bare metal.
For example, launching an instance on GCP looks like this, with your GitHub username in place of `<user>`.

```sh
gcloud compute instances create my-headscale-server \
  --image-project kheeper --image-family bootc-quickstart \
  --machine-type c4-standard-2 \
  --boot-disk-size 20GB \
  --tags headscale \
  --metadata 'bootc-image=us.kheeper.com/bootc/gh/<user>/headscale:0'

gcloud compute firewall-rules create headscale --target-tags headscale \
  --allow tcp:80,tcp:443,udp:3478
```

Then you can `ssh admin@<IP>`, write both files, run `sudo systemctl start headscale` and `sudo systemctl restart caddy`, and add users and nodes with `sudo headscale`.

No domain name? [headscale/easy](easy) configures itself for `https://<IP>` with a Let's Encrypt IP certificate.

## Notes

The image includes the official release binary (checksum pinned) and upstream's hardened systemd unit modified to run with a `DynamicUser` behind Fedora's Caddy.

State lives in `/var/lib/headscale`, a symlink systemd manages into `/var/lib/private`.

The `headscale` CLI must be run with sudo since it talks to the server over a socket owned by the headscale service.

The firewall opens 80/tcp (Let's Encrypt HTTP-01 and redirects), 443/tcp and 3478/udp (embedded DERP's STUN).
