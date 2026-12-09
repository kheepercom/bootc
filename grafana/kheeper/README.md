# grafana/kheeper

[grafana](..) as [Kheeper](https://kheeper.com) launches it on a dedicated server: configured in the dashboard, monitoring itself from the first boot.

Kheeper builds a form from the schema in `/etc/kheeper/schema.d/grafana.json` and renders Grafana's config, its Caddy site and the scrape config from what's entered.
Each change to the config is a new release, which the server boots into.

Grafana is served at the server's own name, `<server>.<org>.<region>.kheeper.app`, or at a domain whose DNS points at the server, with a Let's Encrypt certificate from Caddy.
admin's password is generated unless one is entered, and ships as a systemd credential, `grafana.admin_password`, that only Grafana loads.
Grafana is set back to it each time it starts, so the password in Kheeper is always the one that works.
The key Grafana encrypts data source secrets with is made on first boot and kept in `/var/lib/grafana/secret_key`.

[VictoriaMetrics](https://docs.victoriametrics.com/) on 127.0.0.1:8428, the default data source, scrapes itself, [node_exporter](https://github.com/prometheus/node_exporter) on 127.0.0.1:9100 and the config's scrape targets every 15 seconds, and keeps their metrics for the config's retention, 30 days unless set.
A Node Overview dashboard is provisioned from `/etc/grafana/dashboards`.

SSH keys entered in the config log in as `admin`, a passwordless sudoer.
