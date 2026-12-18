# grafana

[Grafana](https://grafana.com/oss/grafana/) operating system image on a [minimal Fedora server](../server), with [VictoriaMetrics](https://docs.victoriametrics.com/) for metrics, [Loki](https://grafana.com/oss/loki/) for logs and [Tempo](https://grafana.com/oss/tempo/) for traces, and an HTTPS endpoint other machines push all three to.

[Tags](https://kheeper.com/bootc/grafana)

## Launch

Follow the steps in our [derive repo](https://github.com/kheepercom/derive) to add a login user and launch this image on your preferred cloud or bare metal platform.

Grafana will not start until `/etc/grafana/grafana.ini` exists, and [Caddy](https://caddyserver.com) serves it over HTTPS once you add a site for it in `/etc/caddy/Caddyfile.d/grafana.caddyfile`.
Either add both to your derived image or SSH in after boot to write them (and then run `sudo systemctl start grafana` and `sudo systemctl restart caddy`).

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
secret_key = $__file{/run/credentials/grafana.service/grafana.secret_key}
```

```caddy
grafana.example.com {
	import /usr/share/caddy/grafana.caddy
}
```

Caddy gets and renews a Let's Encrypt certificate for the domain once its DNS points at the host.

The secret key, which Grafana encrypts data source credentials with, is made on first boot as a credential in `/etc/credstore.encrypted`, encrypted with the TPM where there is one. It only decrypts on that host, so keep a copy elsewhere to restore a backup on another one: `sudo systemd-creds decrypt /etc/credstore.encrypted/grafana.secret_key -`.
Grafana also imports `grafana.admin_password`, if you'd rather keep the admin password there and set `admin_password = $__file{/run/credentials/grafana.service/grafana.admin_password}`.

To accept pushes, encrypt a token on the host and run `sudo systemctl restart push-auth`:

```sh
sudo install -d -m 0700 /etc/credstore.encrypted
tr -d '\n' | sudo systemd-creds encrypt --name=grafana.push_token - /etc/credstore.encrypted/grafana.push_token
```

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

Then you can `ssh admin@<IP>`, write both files and the push token, and run `sudo systemctl start grafana`, `sudo systemctl restart push-auth` and `sudo systemctl restart caddy`.

No domain name? [grafana/easy](easy) configures itself for `https://<IP>` with a Let's Encrypt IP certificate.

## Push

Machines push to the Grafana host's domain over HTTPS, authenticating with the push token as a bearer token (`Authorization: Bearer <token>`) or as the password with any username.

| Path | Takes | Stored in |
|---|---|---|
| `/otlp/v1/metrics` | OTLP metrics, protobuf | VictoriaMetrics |
| `/otlp/v1/logs` | OTLP logs | Loki |
| `/otlp/v1/traces` | OTLP traces | Tempo |
| `/api/v1/write` | Prometheus remote write | VictoriaMetrics |
| `/loki/api/v1/push` | Loki push | Loki |

An OpenTelemetry SDK or Collector takes `https://grafana.example.com/otlp` as its OTLP/HTTP endpoint and adds the `/v1/<signal>` paths itself.
For example, [Grafana Alloy](https://grafana.com/docs/alloy/) on another machine sending its own metrics, journal and traces from its apps:

```alloy
otelcol.auth.bearer "grafana" {
  token = sys.env("GRAFANA_PUSH_TOKEN")
}

otelcol.exporter.otlphttp "grafana" {
  client {
    endpoint = "https://grafana.example.com/otlp"
    auth     = otelcol.auth.bearer.grafana.handler
  }
}

otelcol.receiver.otlp "apps" {
  http {}
  output {
    metrics = [otelcol.exporter.otlphttp.grafana.input]
    logs    = [otelcol.exporter.otlphttp.grafana.input]
    traces  = [otelcol.exporter.otlphttp.grafana.input]
  }
}

prometheus.exporter.unix "host" {}

prometheus.scrape "host" {
  targets    = prometheus.exporter.unix.host.targets
  forward_to = [prometheus.remote_write.grafana.receiver]
}

prometheus.remote_write "grafana" {
  endpoint {
    url          = "https://grafana.example.com/api/v1/write"
    bearer_token = sys.env("GRAFANA_PUSH_TOKEN")
  }
}

loki.source.journal "host" {
  forward_to = [loki.write.grafana.receiver]
}

loki.write "grafana" {
  endpoint {
    url          = "https://grafana.example.com/loki/api/v1/push"
    bearer_token = sys.env("GRAFANA_PUSH_TOKEN")
  }
}
```

VictoriaMetrics also scrapes Prometheus endpoints on a private network with the host: add [file_sd](https://prometheus.io/docs/prometheus/latest/configuration/configuration/#file_sd_config) JSON files to `/etc/victoria-metrics/scrape.d`.

## Notes

The image includes the official releases (checksums pinned) of Grafana OSS in `/usr/lib/grafana`, VictoriaMetrics, node_exporter, Loki and Tempo, each run as its own user and listening only on localhost. Grafana is on 127.0.0.1:3000 behind Fedora's Caddy; its `protocol`, `http_addr` and `http_port` are fixed on the command line.

Data sources for all three are provisioned and linked: from a log line or a metric's exemplar to its trace, and from a trace to its logs, metrics and service graph. Tempo turns traces into span metrics and a service graph in VictoriaMetrics. A Node Overview dashboard for the host is provisioned from `/etc/grafana/dashboards`, where you can add your own.

Metrics are kept for 30 days, logs for 30 and traces for 14. Set `RETENTION` in `/etc/victoria-metrics/victoria-metrics.env` (like `90d`), `/etc/loki/loki.env` or `/etc/tempo/tempo.env` (like `2160h`) to change them.

Metrics, logs and traces live in `/var/lib/telemetry`. On first boot, if there's a disk with no partitions or signatures, like a dedicated server's second drive, `telemetry-disk.service` formats it and mounts it there. Grafana's own state lives in `/var/lib/grafana`, including the default SQLite database; set `[database]` to use PostgreSQL or MySQL instead.

Everything in `/etc/grafana` is made readable by the `grafana` group at boot, so keep secrets there rather than in world-readable files.

The firewall opens 80/tcp (Let's Encrypt HTTP-01 and redirects) and 443/tcp.
