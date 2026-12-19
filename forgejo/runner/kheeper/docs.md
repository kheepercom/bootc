# Forgejo Actions runners

Each runner takes one job at a time from the Forgejo at `runner.url` in a fresh VM; `runner.runners` says how many run at once, each with `runner.cpus` vCPUs and `runner.memory` GB.
Jobs with `runs-on: native` run directly in the VM, and ones with `runs-on: docker` in a container in it, unless `runner.labels` says otherwise.
`/cache`, up to `runner.cache` GB, is kept from successful jobs on the default branch for the next job of the same name.

For a Forgejo that's only on a tailnet, set `tailscale.auth_key`, and `tailscale.login_server` if it's a headscale.
The key is only used until the server has joined, so a single-use one will do.
Jobs can reach whatever the server can, so give the key a tag, like `tag:runner`, and let that tag reach only Forgejo. On headscale:

```sh
headscale policy get   # add tag:runner, and let it reach Forgejo's port 443
headscale preauthkeys create --tags tag:runner
```

Follow the runners with `sudo journalctl -fu 'forgejo-runner*'`, and see the tailnet with `tailscale status`.

A release's reboot waits, for up to 30 minutes, for running jobs to finish.
