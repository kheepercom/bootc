# forgejo/runner/kheeper

[forgejo/runner](..) as [Kheeper](https://kheeper.com) launches it on a dedicated server: configured in the dashboard, with its secrets encrypted to the server, and with Tailscale to reach a Forgejo that's only on a tailnet.

Kheeper builds a form from the schemas in `/etc/kheeper/schema.d`, renders `/etc/forgejo-runner/runner.env` and `/etc/tailscale/tailscale.env` from what's entered, and ships the Forgejo token and Tailscale auth key as systemd credentials that only the runners and `tailscale-join` load.
Each change to the config is a new release, which the server boots into once its running jobs finish, or after 30 minutes.

SSH keys entered in the config log in as `admin`, a passwordless sudoer.
