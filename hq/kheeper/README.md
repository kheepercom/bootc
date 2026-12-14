# hq/kheeper

[hq](..) as [Kheeper](https://kheeper.com) launches it on a dedicated server, configured in the dashboard.

Kheeper builds a form from the schema in `/etc/kheeper/schema.d/hq.json` and renders `/etc/hq/hq.env` from what's entered.
Each change to the config is a new release, which the server boots into.

`akadmin`'s first password is generated unless entered, and ships as a systemd credential, `hq.admin_password`, that only `hq-setup` loads.
authentik only uses it on first start, so change it in authentik after that.

SSH keys entered in the config log in as `admin`, a passwordless sudoer.
