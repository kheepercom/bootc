# github-runner/kheeper

[github-runner](..) as [Kheeper](https://kheeper.com) launches it on a dedicated server: configured in the dashboard, with the token encrypted to the server.

Kheeper builds a form from the schema in `/etc/kheeper/schema.d/runner.json`, renders `/etc/github-runner/github-runner.env` from what's entered, and ships the token as a systemd credential, `runner.token`, that only the runners load.
Each change to the config is a new release, which the server boots into.

SSH keys entered in the config log in as `admin`, a passwordless sudoer, for `sudo journalctl -fu github-runner-image` and the like.
