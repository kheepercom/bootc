# server/kheeper

[server](..) for hosts on [Kheeper](https://kheeper.com), to release as it is or to build your own image on.

`us.kheeper.com/bootc/server/kheeper:45` and `eu.kheeper.com/bootc/server/kheeper:45`

Kheeper upgrades it to each release, so `bootc-fetch-apply-updates.timer` is off.
SSH keys in the config's `admin.authorized_keys` log in as `admin`, a passwordless sudoer.
