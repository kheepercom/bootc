# grafana

[Grafana](https://grafana.com/oss/grafana/) operating system image on a [minimal Fedora server](../server).

[Tags](https://kheeper.com/bootc/grafana)

## Launch

Follow the steps in our [derive repo](https://github.com/kheepercom/derive) to add a login user and launch this image on your preferred cloud or bare metal platform.

Grafana will not start until `/etc/grafana/grafana.ini` exists, and [Caddy](https://caddyserver.com) serves it over HTTPS once you add a site for it in `/etc/caddy/Caddyfile.d/grafana.caddyfile`.
Either add both to your derived image or SSH in after boot to write them (and then run `sudo systemctl start grafana` and `sudo systemctl reload caddy`).

```Containerfile
FROM us.kheeper.com/bootc/grafana:13

COPY grafana.ini /etc/grafana/grafana.ini
COPY grafana.caddyfile /etc/caddy/Caddyfile.d/grafana.caddyfile
COPY provisioning/ /etc/grafana/provisioning/

# Add a user with an SSH authorized key, etc...
```

```ini
[server]
domain = grafana.example.com
root_url = https://grafana.example.com/

[security]
admin_password = <password>
secret_key = <random string>
```

```caddy
grafana.example.com {
	reverse_proxy 127.0.0.1:3000
}
```

Caddy gets and renews a Let's Encrypt certificate for the domain once its DNS points at the host.

See Grafana's [configuration docs](https://grafana.com/docs/grafana/latest/setup-grafana/configure-grafana/) for everything else, and [provisioning](https://grafana.com/docs/grafana/latest/administration/provisioning/) for data sources and dashboards in `/etc/grafana/provisioning`.

## Alternative Quick Start

As a quicker alternative to deriving an image, you can use a special image name to inject an admin user with your GitHub authorized_keys: `us.kheeper.com/bootc/gh/<user>/grafana:13`.

That injects the keys from `https://github.com/<user>.keys` into the image on pull.
The image can be pulled without credentials.

Generate a script from https://kheeper.com/bootc-quickstart to launch on GCP, AWS or bare metal.
For example, launching an instance on GCP looks like this, with your GitHub username in place of `<user>`.

```sh
gcloud compute instances create my-grafana-server \
  --image-project kheeper --image-family bootc-quickstart \
  --machine-type c4-standard-2 \
  --boot-disk-size 20GB \
  --tags grafana \
  --metadata 'bootc-image=us.kheeper.com/bootc/gh/<user>/grafana:13'

gcloud compute firewall-rules create grafana --target-tags grafana \
  --allow tcp:80,tcp:443
```

Then you can `ssh admin@<IP>`, write both files, and run `sudo systemctl start grafana` and `sudo systemctl reload caddy`.

No domain name? [grafana/easy](easy) configures itself for `https://<IP>` with a Let's Encrypt IP certificate.

## Notes

The image includes the official OSS release (checksum pinned) in `/usr/lib/grafana`, run as the `grafana` user on 127.0.0.1:3000 behind Fedora's Caddy. Its `protocol`, `http_addr` and `http_port` are fixed on the command line.

State lives in `/var/lib/grafana`, including the default SQLite database; set `[database]` to use PostgreSQL or MySQL instead.

Everything in `/etc/grafana` is made readable by the `grafana` group at boot, so keep secrets there rather than in world-readable files.

The firewall opens 80/tcp (Let's Encrypt HTTP-01 and redirects) and 443/tcp.
