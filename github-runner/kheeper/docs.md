# GitHub Actions runners

Each runner takes one job at a time in a fresh VM of Ubuntu set up by GitHub's own runner image scripts; `runner.runners` says how many run at once, each with `runner.cpus` vCPUs and `runner.memory` GB.
They join the organization or repository at `runner.url` with `self-hosted`, `linux`, `x64` and `runner.labels`, using `runner.token`, which only the runners can read.

Jobs boot a base image with GitHub's common toolset, PostgreSQL and Go, and runners take jobs on it as soon as the server boots.
Each tool turned on in `runner.tools` is installed on a copy of it, a few minutes a tool or about half an hour for `all`, and runners start once that's done.
It happens at boot, when the tools or the base image have changed. If it fails, runners start on the previous image, without the change, until the next boot.
Follow it with `sudo journalctl -fu github-runner-image`, and the runners with `sudo journalctl -u 'github-runner@*'`.

Jobs have a disk at `/cache`, which also holds Docker's images and build cache. A successful job on the default branch leaves it for later jobs with the same name, if `runner.token` has the Actions read permission. The [README](https://github.com/kheepercom/bootc/tree/main/github-runner#cache) says how workflows use it.

Before Kheeper reboots the server for a release, `kheeper.drain` stops the runners taking new jobs and waits, for up to 30 minutes, for running jobs to finish.
