# hq

Identity, a private network, git hosting, a password manager and machine secrets for a team, on one server: [authentik](../authentik), [headscale](../headscale), [Forgejo](../forgejo), [Vaultwarden](../vaultwarden) and [OpenBao](https://openbao.org), as an operating system image on a [minimal Fedora server](../server).

[Tags](https://kheeper.com/bootc/hq)

authentik signs people in to the rest, so you manage users in one place.

| | | |
| - | - | - |
| `auth.example.com` | authentik | Users, groups and MFA |
| `headscale.example.com` | headscale | Joins devices to the tailnet, for any user |
| `bao.internal.example.com` | OpenBao | Secrets for machines, managed by authentik's admins, only from the tailnet |
| `code.internal.example.com` | Forgejo | Git and packages, for any user, only from the tailnet |
| `warden.internal.example.com` | Vaultwarden | Passwords, for any user, only from the tailnet |

## Launch

Follow the steps in our [derive repo](https://github.com/kheepercom/derive) to add a login user and launch this image on your preferred cloud or bare metal platform, with at least 4GB of memory.

Point `*.example.com`, or the five names above, at the host, and set your domain in `/etc/hq/hq.env`, either in your derived image or over SSH (and then run `sudo systemctl reboot`):

```sh
DOMAIN=example.com
```

The last three are under the tailnet's domain, `internal.example.com` unless you set another, like `INTERNAL_DOMAIN=example.net`. On the tailnet, every name under it is a device or one of these, so it can't be `DOMAIN` or a domain that contains it. Point its three names at the host too, for Let's Encrypt.

Pick a domain to keep: headscale and Vaultwarden know users by authentik's address, so after a change they'd see everyone as someone new.

Open 80/tcp, 443/tcp, 3478/udp (headscale's STUN) and 41641/udp (the host's own tailnet connections).

## First steps

1. Log in to `https://auth.example.com` as `akadmin`, with the password from `sudo cat /var/lib/hq/admin_password`. It has you set up a passkey or authenticator app, as it does each user the first time they log in. Change the password, and add your users, each with an email address, starting with yourself in the group "authentik Admins". akadmin is only for setting up authentik: it can't log in to the apps, so their first user, and admin, is someone's own account. Send each one the link from "Create recovery link" on their page under Directory > Users, where they set up MFA and pick a password. The same link resets a forgotten password, after their MFA.
2. Join a device to the tailnet with `tailscale up --login-server https://headscale.example.com`. authentik asks each time before it adds a device to your account, so don't agree unless you just started that login yourself. It asks before each login to the other apps too, showing who you're signing in as.
3. From the tailnet, log in to `https://warden.internal.example.com` with "Use single sign-on". Everyone still picks a master password, which authentik never sees and nobody can reset. Bitwarden's apps work with that server URL, and keep showing the passwords they last synced while off the tailnet.

Keep an SSH key somewhere other than this server's Vaultwarden. With it, you can get a link that logs you in without a password or MFA for the next 10 minutes:

```sh
sudo podman exec authentik-worker ak create_recovery_key 10 akadmin
```

## Forgejo

Users get an account the first time they log in through authentik, and authentik's admins are admins. Until someone has, a placeholder user, `hq`, holds the first account, which Forgejo would otherwise make an admin. There are no passwords in Forgejo, so git over HTTPS needs an access token. Git over SSH goes through the host's sshd, which only lets the `git` user in from the tailnet.

Actions has no runners here. Run [forgejo/runner](../forgejo/runner) on another host that's [on the tailnet](#notes).
The two URLs that clouds like AWS fetch to verify the OIDC tokens of Actions jobs, under `/api/actions/.well-known/`, are public.

## Machine secrets

From the tailnet, with OpenBao's `bao` command, log in through authentik as one of its admins and save a secret:

```sh
export BAO_ADDR=https://bao.internal.example.com
bao login -method=oidc
bao kv put secret/deploy token=...
```

Give each machine or workflow its own [policy](https://openbao.org/docs/concepts/policies/) and [login](https://openbao.org/docs/auth/). CI jobs can use the OIDC tokens they already have, with the [JWT method](https://openbao.org/docs/auth/jwt/).

OpenBao unseals itself on boot with a key in `/var/lib/hq`, encrypted with the server's TPM where it has one, so a copy of the disk or a backup can't unseal it. Its secrets are still only as safe as root on this server.
Its root token and recovery key are encrypted the same way, for when authentik is down. Don't revoke that token: `hq-openbao.service` uses it on each boot.
Keep a copy of both somewhere else, like your Vaultwarden, to restore a backup on another server, where you paste them in again:

```sh
sudo systemd-creds decrypt --name=unseal_key /var/lib/hq/openbao_unseal_key.cred
sudo systemd-creds decrypt --name=openbao_init /var/lib/hq/openbao_init.cred
tr -d '\n' | sudo systemd-creds encrypt --name=unseal_key - /var/lib/hq/openbao_unseal_key.cred
sudo systemd-creds encrypt --name=openbao_init - /var/lib/hq/openbao_init.cred
```

Each request is logged to the journal, with secrets hashed: `sudo journalctl -u openbao`.

## Removing someone

Disable a user in authentik, and within a minute `hq-revoke.timer` disables them in Forgejo, ends their Vaultwarden sessions, clears their API key there, and removes their devices from the tailnet. Their OpenBao sessions end within an hour.
Likewise, someone you remove from authentik's admins stops being an admin in Forgejo within a minute, and in OpenBao within an hour.

It only takes access away. If you enable a user again, also clear "Suspended account" for them in Forgejo, under Site administration, and have them join their devices again.
Only authentik's admins can be admins in Forgejo, but it leaves bots you create there alone. Remove deploy keys, and other credentials someone may have copied, yourself.

See what it has revoked with `sudo journalctl -u hq-revoke`.

## Notes

On each boot `hq-setup.service` writes every app's config for `DOMAIN` from the templates in `/usr/share/hq`, so change those in a derived image rather than the files in `/etc`.
It makes the apps' secrets on first boot and keeps them in `/var/lib/hq`.

An authentik [blueprint](https://docs.goauthentik.io/customize/blueprints/), `/usr/share/hq/blueprint.yaml`, sets up single sign-on.
It tells the apps that users' email addresses are verified, which is true as long as only admins can set them, authentik's default.

`hq-tailnet.service` joins the host to its own tailnet as `hq`, which is what gives Forgejo, OpenBao and Vaultwarden a private address, and MagicDNS resolves their names to it.
Caddy refuses requests for them from anywhere else; their public DNS records are only for Let's Encrypt.

Manage the tailnet with the `headscale` command, over SSH. Devices have to log in again every 90 days.

By default users can reach this server, tagged `tag:hq`, and their own devices, and nothing else, and this server can't reach any device. Change that with your own [policy](https://headscale.net/stable/ref/policy/), starting from the one in place:

```sh
sudo headscale policy get >policy.json
sudo headscale policy set -f policy.json
```

For a CI runner, for example, add `"tag:ci": []` to `tagOwners` and `{"action": "accept", "src": ["tag:ci"], "dst": ["tag:hq:443"]}` to `acls`. Then make a key for it to join with: `sudo headscale preauthkeys create --tags tag:ci`.

Use full names like `bao.internal.example.com`, not just `bao`, which is whichever device a user gives that name.

headscale starts once authentik is up, since it needs it to log users in. Devices already connected to each other stay connected while it's down.

Everything to back up is in `/var/lib`: `authentik`, `forgejo`, `hq`, `openbao`, `pgsql`, `private/headscale` and `private/vaultwarden`.
`openbao` can't be read without the copies of its key and root token you keep elsewhere.
Forgejo's secrets aren't in it either: keep copies of [its credentials](../forgejo/README.md#notes) too, and of authentik's, headscale's and Vaultwarden's keys in `/etc/credstore.encrypted`.
