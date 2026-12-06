# Secure Web Server

![CI](https://github.com/nourzeth/secure-web-server/actions/workflows/ci.yml/badge.svg)

An Nginx web server running in Docker on an Ubuntu Server VM (UTM), hardened with UFW, fail2ban and key-only SSH, with automatic health checks via cron and a GitHub Actions pipeline that tests the image and publishes it to Docker Hub.

I built this as a hands-on project to practice Linux administration, container basics, firewalling and CI/CD in one place.

## What it does

- Serves a static page through **Nginx** inside a **Docker** container, with security headers (`X-Content-Type-Options`, `X-Frame-Options`, `Referrer-Policy`) and `server_tokens off`
- Exposes a `/health` endpoint used by the Docker `HEALTHCHECK` and by a cron-based monitor
- Locks the host down with **UFW** (deny incoming by default; only 22, 80 and 443 allowed) and **fail2ban** (bans IPs after repeated failed SSH logins)
- Optionally disables SSH password login and root login (key-only access)
- Checks the site every 5 minutes with a **bash + cron** script and restarts the container if it stops responding
- Builds, tests and publishes the image automatically with **GitHub Actions**

## Architecture

```text
Mac (host)
  |
  |  SSH / HTTP
  v
UTM Ubuntu Server VM
  |
  +-- UFW firewall (22, 80, 443 allowed)
  +-- fail2ban (SSH protection)
  +-- cron -> scripts/healthcheck.sh -> /var/log/secure-web-health.log
  |
  +-- Docker
        |
        +-- secure-web (nginx:alpine, port 80)
```

CI/CD flow:

```text
git push -> GitHub Actions -> build image -> run container -> smoke tests
                                                  |
                                      (main branch only, tests passed)
                                                  v
                                 push amd64 + arm64 image to Docker Hub
```

## Project structure

| Path | Purpose |
| --- | --- |
| `app/index.html` | The static page served by Nginx |
| `nginx/default.conf` | Nginx config: security headers, `/health` endpoint |
| `Dockerfile` | Builds the image from `nginx:alpine` with a `HEALTHCHECK` |
| `docker-compose.yml` | Runs the container with `restart: unless-stopped` |
| `scripts/harden.sh` | Installs and configures UFW and fail2ban |
| `scripts/ssh-harden.sh` | Disables SSH password login and root login |
| `scripts/healthcheck.sh` | Checks `/health` and restarts the container on failure |
| `.github/workflows/ci.yml` | CI pipeline: test, then publish to Docker Hub |

## How to run

Requirements: Ubuntu Server 24.04 (VM or server), Docker and Docker Compose v2.

```bash
git clone https://github.com/nourzeth/secure-web-server.git
cd secure-web-server

# Start the web server
docker compose up -d --build
curl -i http://localhost
curl http://localhost/health

# Harden the host (UFW + fail2ban)
chmod +x scripts/*.sh
sudo ./scripts/harden.sh
```

Optional, only after confirming that key-based SSH login works (keep a second terminal open):

```bash
sudo ./scripts/ssh-harden.sh
```

Health-check with cron (as root; replace `<user>` with your username):

```bash
sudo crontab -e
# add:
*/5 * * * * /home/<user>/secure-web-server/scripts/healthcheck.sh
```

Or run the published image directly:

```bash
docker run -d -p 80:80 <dockerhub-username>/secure-web-server:latest
```

## CI/CD pipeline

The workflow in `.github/workflows/ci.yml` has two jobs:

1. **test**: builds the image, starts the container and checks that the page loads, `/health` returns `ok`, and the `X-Content-Type-Options` header is present.
2. **publish**: runs only on `main` after tests pass. It builds a multi-architecture image (`linux/amd64`, `linux/arm64`) and pushes it to Docker Hub.

Required repository secrets: `DOCKERHUB_USERNAME`, `DOCKERHUB_TOKEN`.

## Verification

## Experiment: Docker and UFW

UFW allowed only ports 22, 80 and 443. I started a container with
`docker run -d -p 8080:80 nginx:alpine` and scanned the VM from my Mac.

- allowed only## ExpeandExperimeshowed port 8080 as open, even though UFW did not allow it.
  Docker bypassed UFW.
-ntainer wiI restarted the container with
UFW allowed only ports 
  Thenriment: failed andent: Docshowed port 8080 aser and UFW


- ExperimenDocker writes its own iptables rules for published ports, so the traffic does not go
  through the UFW rules. Binding the port to localhost removes the external rule.

## What I learned

- I learned that set -euo pipefail makes bash scripts fail early instead of continuing after an error.
 -e stops the script at the first failed command, -u stops it when a variable is not set, 
 and pipefail makes a pipeline (a | b) fail if any command in it fails. 
 I tested each option separately on my VM and compared the results with and without it.
     
- I learned that a firewall like UFW does not always protect Docker published ports.
  I tested it on my VM: with -p 8080:80 the port was open from outside, and with -p 127.0.0.1:8080:80 it was filtered.


## Limitations and next steps

- HTTPS is not configured yet (plan: Nginx + Let's Encrypt)
- Monitoring is a simple script; plan to add Prometheus + Grafana
- Infrastructure is set up by scripts; plan to rewrite it with Terraform/Ansible
- Run the container as a non-root user and add image vulnerability scanning (Trivy) to the pipeline

## Notes

Configuration drafts were created with AI assistance (Claude). I reviewed, tested and modified them on my own VM.

## Author

Suxrob Eshonqulov | [GitHub](https://github.com/nourzeth) | [LinkedIn](https://www.linkedin.com/in/sukhrob-eshonqulov)
