# grafana/kheeper

[grafana](..) as [Kheeper](https://kheeper.com) launches it on a dedicated server, configured in the dashboard.

Kheeper builds a form from the schema in `/etc/kheeper/schema.d/grafana.json` and renders Grafana's config, its Caddy site, retention and scrape targets from what's entered.
Each change to the config is a new release, which the server boots into.

Grafana is served at the server's own name, `<server>.<org>.<region>.kheeper.app`, or at a domain whose DNS points at the server.
admin's password and the [push](../README.md#push) token are generated unless entered, and ship as systemd credentials that only Grafana and push-auth load.
Grafana is set back to admin's password each time it starts, so the password in Kheeper is always the one that works.
The key Grafana encrypts data source secrets with is made on first boot, as a credential in `/etc/credstore.encrypted/grafana.secret_key`.

SSH keys entered in the config log in as `admin`, a passwordless sudoer.
