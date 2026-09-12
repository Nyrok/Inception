*This project has been created as part of the 42 curriculum by hkonte.*

# Inception

## Description

Inception is a system administration project from the 42 curriculum. The goal is to
build a small, self-hosted web infrastructure with Docker Compose, where every service
runs in its own container built from a Dockerfile written by hand (no ready-made images
from Docker Hub except the `debian` base image).

The stack serves a WordPress website over HTTPS:

| Service     | Base image        | Role                                              |
|-------------|-------------------|---------------------------------------------------|
| `nginx`     | `debian:bookworm` | Only entry point, port 443, TLS 1.2 / 1.3 only     |
| `wordpress` | `debian:bookworm` | WordPress + php-fpm (port 9000, internal only)    |
| `mariadb`   | `debian:bookworm` | Database (port 3306, internal only)               |

```
                       443 (TLS)
   browser ───────────────────────► nginx
                                       │ fastcgi :9000
                                       ▼
                                   wordpress ──── :3306 ────► mariadb
                                       │                        │
                                  volume "wordpress"       volume "mariadb"
                              /home/hkonte/data/wordpress  /home/hkonte/data/mariadb
```

The site is reachable at `https://hkonte.42.fr` (self-signed certificate).

## Instructions

Requirements: a Linux virtual machine with `docker`, `docker compose` (v2), `make`
and `openssl`.

```sh
# 1. Point the domain to the machine
echo "127.0.0.1 hkonte.42.fr" | sudo tee -a /etc/hosts

# 2. Build and start (creates srcs/.env and secrets/ on first run)
make

# 3. Open https://hkonte.42.fr  (accept the self-signed certificate)
```

Other targets: `make down` (stop and remove containers), `make logs`, `make ps`,
`make clean` (also remove images and volumes), `make fclean` (also wipe host data),
`make re`.

See [USER_DOC.md](USER_DOC.md) and [DEV_DOC.md](DEV_DOC.md) for more.

## Project description

### Use of Docker and sources

Each service has its own directory under `srcs/requirements/<service>/` containing a
`Dockerfile`, a `conf/` folder (service configuration) and a `tools/` folder (the
entrypoint script). `srcs/docker-compose.yml` wires the three services together;
the `Makefile` at the root drives Docker Compose.

Every container runs its daemon as PID 1 in the foreground (`nginx -g "daemon off;"`,
`php-fpm8.2 -F`, `mariadbd`). Entrypoint scripts only do one-time initialisation
(certificate generation, database bootstrap, WordPress install) and then `exec` the
daemon, so no `tail -f` / `sleep infinity` hacks are needed and signals reach the
process correctly.

### Main design choices

- **Debian bookworm** (penultimate stable) as base for all images: same tooling
  everywhere, packaged php-fpm / mariadb / nginx, no compilation.
- **Idempotent entrypoints**: each script checks whether the data already exists
  before initialising, so restarts never re-install anything.
- **wp-cli** performs the WordPress install non-interactively, which lets the
  administrator user be created from environment variables and secrets.
- **Self-signed certificate** generated at first start of nginx (kept inside the
  container, regenerated if the container is recreated).

### Virtual Machines vs Docker

A virtual machine emulates a full computer with its own kernel; each VM boots an
entire OS, which costs gigabytes of disk and minutes of startup. A Docker container is
just an isolated process group sharing the host kernel (namespaces + cgroups): it starts
in milliseconds and its image only contains the files the service needs. VMs give
stronger isolation and can run a different kernel/OS; containers give density, speed
and reproducible builds. Here the VM provides the Linux host, and Docker runs the
services inside it.

### Secrets vs Environment Variables

Environment variables are convenient but leak easily: they appear in `docker inspect`,
in child processes and in logs. Docker secrets are mounted as files in
`/run/secrets/<name>` (tmpfs), visible only to the containers that declare them.
This project keeps non-sensitive configuration (domain, database name, user names) in
`srcs/.env` and every password in `secrets/*.txt`, which is git-ignored and mounted as
Docker secrets. No password ever appears in a Dockerfile or in the compose file.

### Docker Network vs Host Network

With `network_mode: host` a container shares the host network stack: no isolation,
port conflicts, and every service would be exposed. A user-defined bridge network
(`inception` here) gives containers their own IPs, built-in DNS by service name
(`mariadb`, `wordpress`) and lets us expose only what we want. Only nginx publishes a
port (443); php-fpm and MariaDB are reachable exclusively from inside the network.

### Docker Volumes vs Bind Mounts

A bind mount maps an arbitrary host path into the container; it is simple but ties the
compose file to the host layout and is managed outside Docker. A named volume is
created and managed by Docker (`docker volume ls / inspect / rm`), can be backed up and
reused between containers by name. The subject requires named volumes stored under
`/home/hkonte/data`, so the volumes are declared with the `local` driver and
`driver_opts` pointing to that directory: Docker manages them, but the data lives at a
known place on the host.

## Resources

- Docker documentation: https://docs.docker.com/ (Dockerfile reference, Compose file
  reference, volumes, networks, secrets)
- Best practices for writing Dockerfiles:
  https://docs.docker.com/build/building/best-practices/
- PID 1 and signal handling in containers:
  https://blog.phusion.nl/2015/01/20/docker-and-the-pid-1-zombie-reaping-problem/
- nginx + php-fpm: https://nginx.org/en/docs/ and https://www.php.net/manual/en/install.fpm.php
- MariaDB: https://mariadb.com/kb/en/mariadb-install-db/ and
  https://mariadb.com/kb/en/server-system-variables/
- wp-cli: https://wp-cli.org/ and https://developer.wordpress.org/cli/commands/
- Mozilla SSL configuration generator: https://ssl-config.mozilla.org/

### Use of AI

AI (Claude) was used as a pair-programming assistant for:

- drafting the initial Dockerfiles, entrypoint scripts and `docker-compose.yml`, then
  reviewed and tested by hand (build, TLS check with `openssl s_client`, restart and
  persistence checks);
- writing the first version of this README, `USER_DOC.md` and `DEV_DOC.md`;
- explaining concepts (PID 1, named volumes with `driver_opts`, Docker secrets).

All generated content was read, understood and validated before being kept.
