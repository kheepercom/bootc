# bootc

Bootable OS images for open source software, rebuilt nightly, updated automatically to new releases, and tested on real instances before each release.

| Image | |
| ----- | - |
| [server](server) ([kheeper](server/kheeper)) | Minimal Fedora server the others build on |
| [authentik](authentik) ([easy](authentik/easy)) | Identity provider |
| [forgejo](forgejo) ([easy](forgejo/easy), [runner](forgejo/runner)) | Git forge and Actions runner |
| [github-runner](github-runner) | GitHub Actions runner |
| [grafana](grafana) ([easy](grafana/easy)) | Dashboards |
| [headscale](headscale) ([easy](headscale/easy)) | Tailscale control server |
| [hq](hq) | authentik, Forgejo, headscale, OpenBao and Vaultwarden with single sign-on |
| [pihole](pihole) | DNS sinkhole |
| [postgres](postgres) ([easy](postgres/easy)) | PostgreSQL |
| [rustfs](rustfs) ([easy](rustfs/easy)) | S3-compatible object storage |
| [vaultwarden](vaultwarden) ([easy](vaultwarden/easy)) | Bitwarden-compatible password manager |

The easy images configure themselves on first boot to serve the host's public IP with a Let's Encrypt IP certificate, for getting started without a domain name.

[bootc quickstart](quickstart) boots these, or any other bootc image, on Google Cloud, AWS or bare metal without building disk images.
