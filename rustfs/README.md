# rustfs

[RustFS](https://rustfs.com) S3-compatible object storage operating system image on a [minimal Fedora server](../server).

[Tags](https://kheeper.com/bootc/rustfs)

## Launch

Follow the steps in our [derive repo](https://github.com/kheepercom/derive) to add a login user and launch this image on your preferred cloud or bare metal platform.

RustFS will not start until `/etc/rustfs/rustfs.env` exists, and [Caddy](https://caddyserver.com) serves it over HTTPS once you add a site for it in `/etc/caddy/Caddyfile.d/rustfs.caddyfile`.
Either add both to your derived image or SSH in after boot to write them (and then run `sudo systemctl start rustfs` and `sudo systemctl restart caddy`).

```Containerfile
FROM us.kheeper.com/bootc/rustfs:1

COPY --chmod=0600 rustfs.env /etc/rustfs/rustfs.env
COPY rustfs.caddyfile /etc/caddy/Caddyfile.d/rustfs.caddyfile

# Add a user with an SSH authorized key, etc...
```

```sh
RUSTFS_ACCESS_KEY=admin
RUSTFS_SECRET_KEY=<random, at least 8 characters>
# Optional, for clients that address buckets as <bucket>.s3.example.com.
RUSTFS_SERVER_DOMAINS=s3.example.com
```

```caddy
s3.example.com {
	handle /rustfs/console/* {
		reverse_proxy 127.0.0.1:9001
	}
	handle {
		reverse_proxy 127.0.0.1:9000 {
			transport http {
				keepalive 30s
			}
			flush_interval -1
		}
	}
}
```

To keep the secret key off the disk in plain text, encrypt it on the host as a credential, which `rustfs.service` imports, and point RustFS at it in place of `RUSTFS_SECRET_KEY`:

```sh
sudo install -d -m 0700 /etc/credstore.encrypted
tr -d '\n' | sudo systemd-creds encrypt --name=rustfs.secret_key - /etc/credstore.encrypted/rustfs.secret_key
echo RUSTFS_SECRET_KEY_FILE=/run/credentials/rustfs.service/rustfs.secret_key | sudo tee -a /etc/rustfs/rustfs.env
```

It only decrypts on that host, so keep a copy of the key elsewhere to restore a backup on another one.

Caddy gets and renews a Let's Encrypt certificate for the domain once its DNS points at the host.

S3 clients use `https://s3.example.com` with the access and secret keys, in region `us-east-1`.
The console is at `https://s3.example.com/rustfs/console/`.
See RustFS's [documentation](https://docs.rustfs.com) for everything else.

## Alternative Quick Start

As a quicker alternative to deriving an image, you can use a special image name to inject an admin user with your GitHub authorized_keys: `us.kheeper.com/bootc/gh/<user>/rustfs:1`.

That injects the keys from `https://github.com/<user>.keys` into the image on pull.
The image can be pulled without credentials.

Generate a script from https://kheeper.com/bootc-quickstart to launch on GCP, AWS or bare metal.
For example, launching an instance on GCP looks like this, with your GitHub username in place of `<user>`.

```sh
gcloud compute instances create my-rustfs-server \
  --image-project kheeper --image-family bootc-quickstart \
  --machine-type e2-medium \
  --boot-disk-size 100GB \
  --tags rustfs \
  --metadata 'bootc-image=us.kheeper.com/bootc/gh/<user>/rustfs:1'

gcloud compute firewall-rules create rustfs --target-tags rustfs \
  --allow tcp:80,tcp:443
```

Then you can `ssh admin@<IP>`, write both files, and run `sudo systemctl start rustfs` and `sudo systemctl restart caddy`.

No domain name? [rustfs/easy](easy) configures itself for `https://<IP>` with a Let's Encrypt IP certificate.

## Notes

The image includes the official release (checksum pinned, debug info stripped) as `/usr/bin/rustfs` and runs it as a single-drive server with a dynamic user, storing objects in `/var/lib/rustfs`, with the S3 API on 127.0.0.1:9000 and the console on 127.0.0.1:9001 behind Fedora's Caddy.
Those settings are in the unit's `Environment=`, and `/etc/rustfs/rustfs.env` overrides them.

Caddy's upstream keep-alive stays below RustFS's 75 second idle timeout, so large uploads don't land on a connection RustFS has closed, and it streams bodies without buffering, as RustFS [asks of proxies](https://github.com/rustfs/rustfs/blob/main/docs/operations/reverse-proxy.md).

The firewall opens 80/tcp (Let's Encrypt HTTP-01 and redirects) and 443/tcp.
