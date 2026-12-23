# github-runner

[GitHub Actions runner](https://docs.github.com/en/actions/hosting-your-own-runners) operating system image on a [minimal Fedora server](../server), running each job in a fresh VM of the same Ubuntu image GitHub's hosted runners use.

[Tags](https://kheeper.com/bootc/github-runner)

## Launch

It runs on bare metal: each job is a KVM virtual machine.
Follow the steps in our [derive repo](https://github.com/kheepercom/derive) to add a login user and launch this image.

Runners will not start until `/etc/github-runner/github-runner.env` exists.
Each `github-runner@<n>` runs one job at a time, and `RUNNERS` says how many the host runs at once:

```Containerfile
FROM us.kheeper.com/bootc/github-runner:2

COPY github-runner.env /etc/github-runner/github-runner.env

# Add a user with an SSH authorized key, etc...
```

```sh
URL=https://github.com/my-org
TOKEN=github_pat_...
RUNNERS=3
# Optional labels, added to self-hosted, linux and x64.
LABELS=big
# Optional size of each job's VM, 4 vCPUs and 8G by default.
CPUS=4
MEMORY=8G
# Optional tools to add to the image jobs boot.
TOOLS="rust java"
```

`URL` is an organization or a repository.
`TOKEN` is a fine-grained personal access token with the organization's **Self-hosted runners** read and write permission, or the repository's **Administration** read and write permission (a classic token needs `admin:org` or `repo`).
Add the **Actions** read permission, on the repositories whose jobs run here, to keep [caches](#cache) between jobs.
In place of `TOKEN`, `TOKEN_FILE` can name a file holding it, such as a [systemd credential](https://systemd.io/CREDENTIALS/) in `%d`.

Jobs with `runs-on: self-hosted`, or any of the runner's labels, then run here.

## The runner image

Jobs boot a VM of Ubuntu 26.04 set up by the install scripts of [actions/runner-images](https://github.com/actions/runner-images), the ones GitHub's hosted runners are built with, from a pinned commit.
This image ships a base disk with what those runners call the common toolset: Docker, Git, Node.js, Python, PowerShell, the AWS, Azure, Google Cloud and GitHub CLIs, the common apt packages, PostgreSQL and Go.
Runners take jobs on it as soon as the server boots.

`TOOLS` adds tools from the rest of the hosted image, separated by spaces, or `all` for all of them:

`android`, `apache`, `awf`, `bazel`, `chrome`, `clang`, `cmake`, `codeql`, `container_tools`, `copilot_cli`, `dotnet`, `edge`, `firefox`, `gcc_compilers`, `gfortran`, `haskell`, `homebrew`, `java`, `kotlin`, `kubernetes_tools`, `mysql`, `nginx`, `ninja`, `node_versions`, `packer`, `php`, `powershell_az`, `pypy`, `python_versions`, `ruby`, `rust`, `selenium`, `swift`, `vcpkg`

`github-runner-image` then installs them on a copy of the base disk, with the same scripts and their tests, in a VM.
Some bring others along: `android`, `kotlin` and `selenium` install `java` too, and `ninja` installs `cmake`.
It takes a few minutes a tool, and about half an hour with `all`; runners start once it's done.
Follow it with `sudo journalctl -fu github-runner-image`.
It runs only at boot, and only when `TOOLS` or the base disk has changed.
If it fails, runners start on the previous disk and it tries again at the next boot, or when you run `sudo systemctl restart github-runner-image`; with no previous disk, it retries every 15 minutes.

The pinned commit moves when GitHub publishes a new Ubuntu 26.04 image, about weekly.

## Cache

Each job's VM has a disk at `/cache`, which also holds Docker's images, volumes and build cache.
When a job succeeds on the default branch, after a push, a schedule or a manual run, its disk is kept, and later jobs with the same name in that workflow and repository start from a copy.
Other jobs, such as those for pull requests, start from a copy too, but their changes are thrown away.
When two runs of a job overlap, each has its own copy, and the last to finish is the one kept.

So images that jobs pull are already there, and package managers can keep their downloads there in place of `actions/cache`:

```yaml
jobs:
  test:
    runs-on: self-hosted
    env:
      npm_config_cache: /cache/npm
      GOMODCACHE: /cache/go
```

A job with its own `container` also needs `volumes: ["/cache:/cache"]`.
For image builds, have `docker/setup-buildx-action` keep its builder:

```yaml
- uses: docker/setup-buildx-action@v3
  with: {name: cached, keep-state: true}
```

The token needs the **Actions** read permission, since the host asks GitHub which job a VM is running; without it, `/cache` starts out empty.

Pull requests can read what the default branch's jobs leave in the cache, so don't leave secrets there.

A disk that's over 80% full, of 100GB, is dropped and the next job starts without one.
When the filesystem they're on is over 80% full, the least recently used disks are deleted.

## Disks

Runner images, cache disks and job disks live in `/var/lib/github-runner`.
If the host has an NVMe disk with no partitions and no filesystem, `github-runner-disk` formats it as XFS, labelled `gh-runner`, and mounts it there; otherwise they stay on `/var`.
Cache copies are instant on XFS or Btrfs.
Installing tools needs about twice the disk they take, up to about 150GB with `all`.

## Draining

While `/run/github-runner/drain` exists, a slot waits before registering a runner for its next job, so jobs that are running finish and no new ones start.
Removing it, or a reboot, soft or not, lets them take jobs again.

## Notes

Each job boots a new VM with its own copy-on-write disk over the runner image, which is deleted when the job ends.
As on GitHub's hosted runners, jobs run as `runner` with passwordless sudo, Docker and the whole hosted toolset, and the VM powers off after one job.

The runner itself comes from this image (checksum pinned) on a read-only disk, so a runner update doesn't need a new runner image.

The host registers a [just-in-time runner](https://docs.github.com/en/rest/actions/self-hosted-runners#create-configuration-for-a-just-in-time-runner-for-an-organization) for each job, so the token never reaches a VM, and unregisters it if the job's VM is stopped.
The runner's output shows up in `sudo journalctl -u 'github-runner@*'`.

A VM's memory isn't reserved up front, and freed memory goes back to the host, but set `RUNNERS` no higher than the host could hold at `MEMORY` each.

QEMU runs as an unprivileged user that sees only its own job's disks.
VMs use user-mode networking, so they can't reach each other, services on the host's localhost or a cloud's metadata.
No ports are opened: runners only connect out to GitHub.
Don't use it for public repositories, where pull requests from forks can run jobs.
