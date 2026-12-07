# github-runner

[GitHub Actions runner](https://docs.github.com/en/actions/hosting-your-own-runners) operating system image on a [minimal Fedora server](../server), running each job in a fresh container of GitHub's own runner image with its own Docker daemon.

[Tags](https://kheeper.com/bootc/github-runner)

## Launch

Follow the steps in our [derive repo](https://github.com/kheepercom/derive) to add a login user and launch this image on your preferred cloud or bare metal platform.

Runners will not start until `/etc/github-runner/github-runner.env` exists.
Each enabled `github-runner@<n>` runs one job at a time, so enable as many as the host should run at once:

```Containerfile
FROM us.kheeper.com/bootc/github-runner:2

COPY github-runner.env /etc/github-runner/github-runner.env
RUN systemctl enable github-runner@1 github-runner@2 github-runner@3 github-runner@4

# Add a user with an SSH authorized key, etc...
```

```sh
URL=https://github.com/my-org
TOKEN=github_pat_...
# Optional labels, added to self-hosted, linux and x64.
LABELS=big
```

`URL` is an organization or a repository.
`TOKEN` is a fine-grained personal access token with the organization's **Self-hosted runners** read and write permission, or the repository's **Administration** read and write permission (a classic token needs `admin:org` or `repo`).

Jobs with `runs-on: self-hosted`, or any of the runner's labels, then run here.

## Alternative Quick Start

As a quicker alternative to deriving an image, you can use a special image name to inject an admin user with your GitHub authorized_keys: `us.kheeper.com/bootc/gh/<user>/github-runner:2`.

That injects the keys from `https://github.com/<user>.keys` into the image on pull.
The image can be pulled without credentials.

Generate a script from https://kheeper.com/bootc-quickstart to launch on GCP, AWS or bare metal.
For example, launching an instance on GCP looks like this, with your GitHub username in place of `<user>`.

```sh
gcloud compute instances create my-github-runner \
  --image-project kheeper --image-family bootc-quickstart \
  --machine-type c4-standard-8 \
  --boot-disk-size 100GB \
  --metadata 'bootc-image=us.kheeper.com/bootc/gh/<user>/github-runner:2'
```

Then you can `ssh admin@<IP>`, write /etc/github-runner/github-runner.env and start the runners:

```sh
sudo systemctl enable --now github-runner@{1..4}
sudo journalctl -fu 'github-runner@*'
```

## Notes

Each job runs in a new container whose root is an overlay on GitHub's official [runner image](https://github.com/actions/runner/pkgs/container/actions-runner) (Ubuntu 24.04, digest pinned, plus iptables and nightly Ubuntu updates).
That image sits read-only in `/usr/lib/github-runner/rootfs` and updates with the OS; each job writes to its own layer under `/var`, which is gone when the job ends.
As on GitHub's hosted runners, jobs run as `runner` with passwordless sudo and their own Docker daemon, but with few other tools: install what a job needs with apt or a `setup-*` action.

The host registers a [just-in-time runner](https://docs.github.com/en/rest/actions/self-hosted-runners#create-configuration-for-a-just-in-time-runner-for-an-organization) for each job, so the token never reaches a job and no runner registration outlives its job.

For speed, each `github-runner@<n>` keeps its Docker images, build cache and tool cache (`/opt/hostedtoolcache`, filled by the `setup-*` actions) for its next job, in `/var/lib/github-runner/<n>`, and starts them over after a week.

Job containers are privileged so that Docker works in them.
Concurrent jobs don't share files, processes, networks or Docker daemons, but any job can take over the host with sudo, so run only your own workflows: don't use it for public repositories, where pull requests from forks can run jobs.

No ports are opened: runners only connect out to GitHub.
