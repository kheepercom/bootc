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
```

`URL` is an organization or a repository.
`TOKEN` is a fine-grained personal access token with the organization's **Self-hosted runners** read and write permission, or the repository's **Administration** read and write permission (a classic token needs `admin:org` or `repo`).
In place of `TOKEN`, `TOKEN_FILE` can name a file holding it, such as a [systemd credential](https://systemd.io/CREDENTIALS/) in `%d`.

Jobs with `runs-on: self-hosted`, or any of the runner's labels, then run here.

## The runner image

On first boot, `github-runner-image` builds the image jobs boot from a pinned commit of [actions/runner-images](https://github.com/actions/runner-images): the same Packer template and install scripts GitHub builds its hosted Ubuntu 26.04 (`ubuntu-latest`) image from, on Ubuntu's cloud image with QEMU in place of Azure.
That takes about an hour and tens of gigabytes of downloads, and runners register with GitHub only once it's done; a failed build retries every 15 minutes.
Follow it with `sudo journalctl -fu github-runner-image`.

The pin moves to runner-images' latest commit when GitHub publishes a new Ubuntu 26.04 image, about weekly, and hosts then build it in the background and move jobs to it once it's done.

Packer's license allows this use but not shipping Packer in this image, so the build downloads it from HashiCorp.

## Disks

Runner images and job disks live in `/var/lib/github-runner`.
If the host has an NVMe disk with no partitions and no filesystem, `github-runner-disk` formats it as XFS, labelled `gh-runner`, and mounts it there; otherwise they stay on `/var`.
A build needs about 200GB free.

## Draining

While `/run/github-runner/drain` exists, a slot waits before registering a runner for its next job, so jobs that are running finish and no new ones start.
Removing it, or a reboot, soft or not, lets them take jobs again.

## Notes

Each job boots a new VM with its own copy-on-write disk over the runner image, which is deleted when the job ends.
As on GitHub's hosted runners, jobs run as `runner` with passwordless sudo, Docker and the whole hosted toolset, and the VM powers off after one job.

The runner itself comes from this image (checksum pinned) on a read-only disk, so a runner update doesn't need a new runner image.

The host registers a [just-in-time runner](https://docs.github.com/en/rest/actions/self-hosted-runners#create-configuration-for-a-just-in-time-runner-for-an-organization) for each job, so the token never reaches a VM, and unregisters it if the job's VM is stopped.
The runner's output shows up in `sudo journalctl -u 'github-runner@*'`.

A VM's memory isn't reserved up front, and freed memory goes back to the host, but set `RUNNERS` no higher than the host could hold at `MEMORY` each, plus 16G while a runner image builds.

VMs use user-mode networking, so they can't reach each other.
No ports are opened: runners only connect out to GitHub.
Don't use it for public repositories, where pull requests from forks can run jobs.
