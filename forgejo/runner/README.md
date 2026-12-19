# forgejo runner

[Forgejo Runner](https://forgejo.org/docs/latest/admin/actions/) operating system image on a [minimal Fedora server](../../server), running each Forgejo Actions job in a fresh VM.

[Tags](https://kheeper.com/bootc/forgejo/runner)

## Launch

Each job is a KVM virtual machine, so it runs on bare metal or on a cloud instance with nested virtualization.
Follow the steps in our [derive repo](https://github.com/kheepercom/derive) to add a login user and launch this image.

Runners will not start until `/etc/forgejo-runner/runner.env` exists.
Each `forgejo-runner@<n>` runs one job at a time, and `RUNNERS` says how many the host runs at once:

```Containerfile
FROM us.kheeper.com/bootc/forgejo/runner:13

COPY --chmod=0600 runner.env /etc/forgejo-runner/runner.env

# Add a user with an SSH authorized key, etc...
```

```sh
URL=https://git.example.com
TOKEN=...
RUNNERS=3
# Optional labels, with these defaults.
LABELS=native:host,docker:docker://data.forgejo.org/oci/node:24-trixie
# Optional size of each job's VM, 4 vCPUs and 8G by default.
CPUS=4
MEMORY=8G
# Optional size limit of each cache disk, 50G by default.
CACHE=50G
```

`URL` is a Forgejo instance (17 or newer), or one organization (`https://git.example.com/my-org`) or repository (`https://git.example.com/my-org/my-repo`) on it.
`TOKEN` is an access token with `read:repository` and, to match `URL`, `write:admin`, `write:organization` or `write:repository`.
In place of `TOKEN`, `TOKEN_FILE` can name a file holding it.

## Jobs

Jobs with `runs-on: native` run directly in the VM, as root on Fedora with Podman, Buildah, Git, Node.js, Python, GCC and Make.
They can install anything else with `dnf`.

Jobs with `runs-on: docker`, or with their own `container.image`, run in a container in the VM.
It's privileged and has the VM's Podman socket at `/var/run/docker.sock`, so image builds, service containers and Testcontainers work.

## Cache

Each job's VM has a disk at `/cache`, which holds:

- Podman's images and layers
- what `actions/cache` saves
- root's `~/.cache`, `~/.npm` and `~/go/pkg/mod`, and tools from actions like `setup-go`
- anything else a job puts there; containers have it too

When a job succeeds on the default branch, after a push, a schedule or a manual run, its disk is kept and later jobs with the same name in that repository start from a copy.
Other jobs, such as those for pull requests, start from a copy too, but their changes are thrown away.

Pull requests can therefore read what the default branch's jobs leave in the cache, so don't leave secrets there.

A disk that's over 80% full is dropped and the next job starts without one.
When the filesystem they're on is over 80% full, the least recently used disks are deleted.

## Disks

Cache disks and running jobs' disks live in `/var/lib/forgejo-runner`.
If the host has an NVMe disk with no partitions and no filesystem, `forgejo-runner-disk` formats it as XFS, labelled `fj-runner`, and mounts it there; otherwise they stay on `/var`.
Cache copies are instant on XFS or Btrfs.

## Notes

The host asks Forgejo for waiting jobs, then registers a runner that can take only one job, and boots a VM for it.
`TOKEN` never reaches a VM.

QEMU runs as an unprivileged user that sees only its own job's files.
VMs can't reach each other, services on the host's localhost or a cloud's metadata, but they can reach whatever else the host can.
No ports are opened: the host and VMs only connect out.

Stopping a runner waits for its job to finish. A reboot waits too, for up to 30 minutes.

Follow the runners with `sudo journalctl -fu 'forgejo-runner*'`.
