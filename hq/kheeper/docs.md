# Identity, network, git, passwords and machine secrets

[authentik](https://goauthentik.io) signs people in to everything else on the server, under `hq.domain` and `hq.internal_domain`, which defaults to `internal.<domain>`:

| Name | |
| ---- | - |
| `auth.<domain>` | authentik, for users and groups. Log in first as `akadmin` with `hq.admin_password`, and add yourself as a user in the group "authentik Admins": akadmin can't log in to the other apps. Send new users the link from "Create recovery link" on their page under Directory > Users; they set up a passkey or authenticator app and pick a password. |
| `headscale.<domain>` | headscale, the tailnet's control server: `tailscale up --login-server https://headscale.<domain>` |
| `bao.<internal domain>` | OpenBao, for machines' secrets. authentik's admins log in with `bao login -method=oidc`, only from the tailnet. |
| `code.<internal domain>` | Forgejo, only from the tailnet. It has no Actions runners. |
| `warden.<internal domain>` | Vaultwarden, for Bitwarden's apps with the server set to it, only from the tailnet. |

All five names need DNS pointing at the server; nothing starts serving until Let's Encrypt can reach it there.

`hq.admin_password` is only used when the server first starts. Change akadmin's password in authentik after that.

Manage the tailnet with the `headscale` command over SSH, like `sudo headscale nodes list`.
