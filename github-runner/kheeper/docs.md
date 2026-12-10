# GitHub Actions runners

Each runner takes one job at a time in a fresh VM of GitHub's hosted Ubuntu image; `runner.runners` says how many run at once, each with `runner.cpus` vCPUs and `runner.memory` GB.
They join the organization or repository at `runner.url` with `self-hosted`, `linux`, `x64` and `runner.labels`, using `runner.token`, which only the runners can read.

The image jobs boot from is built on the server's first boot, which takes about an hour; runners register once it's done.
Follow it with `sudo journalctl -fu github-runner-image`, and the runners with `sudo journalctl -u 'github-runner@*'`.

Before Kheeper reboots the server for a release, `kheeper.drain` stops the runners taking new jobs and waits, for up to 30 minutes, for running jobs to finish.
