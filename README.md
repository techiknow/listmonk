<a href="https://zerodha.tech"><img src="https://zerodha.tech/static/images/github-badge.svg" align="right" /></a>

[![listmonk-logo](https://user-images.githubusercontent.com/547147/231084896-835dba66-2dfe-497c-ba0f-787564c0819e.png)](https://listmonk.app)

listmonk is a standalone, self-hosted, newsletter and mailing list manager. It is fast, feature-rich, and packed into a single binary. It uses a PostgreSQL database as its data store.

[![listmonk-dashboard](https://github.com/user-attachments/assets/689b5fbb-dd25-4956-a36f-e3226a65f9c4)](https://listmonk.app)

Visit [listmonk.app](https://listmonk.app) for more info. Check out the [**live demo**](https://demo.listmonk.app).

## Deployment (Dockge + Nginx Proxy Manager)

This stack is aligned with the Infrastructure deployment model (`/opt/stacks/listmonk`, external `proxy_net` for NPM ingress, and external `services_net` for shared PostgreSQL).

### 1. Host & Network Prerequisites

```bash
# Ensure shared external Docker networks exist
docker network create proxy_net 2>/dev/null || true
docker network create services_net 2>/dev/null || true

# Prepare stack directory and non-root upload bind mount (UID/GID 1001:1001)
cd /opt/stacks/listmonk
mkdir -p ./data/uploads
chown -R 1001:1001 ./data

# Configure environment secrets
cp .env.example .env
chmod 600 .env
# Edit .env and set LISTMONK_db__password (and optional LISTMONK_ADMIN_USER / LISTMONK_ADMIN_PASSWORD)
```

### 2. Provision Database in Shared PostgreSQL

Create a dedicated database and least-privilege user inside the shared `postgres` container on `services_net`:

```sql
CREATE USER listmonk WITH PASSWORD 'CHANGE_ME_STRONG_PASSWORD';
CREATE DATABASE listmonk OWNER listmonk;
```

### 3. Build & Start

```bash
GIT_HASH=$(git rev-parse --short HEAD) docker compose up -d --build
```

In **Admin -> Settings -> Media**, set the filesystem upload path to `/listmonk/uploads`.

### 4. Nginx Proxy Manager & Monitoring

* **NPM Proxy Host:**
  * Scheme: `http`
  * Forward Hostname / IP: `listmonk`
  * Forward Port: `9000`
  * Enable **Block Common Exploits**, **Websockets Support**, **SSL (Let's Encrypt)**, **Force SSL**, **HTTP/2 Support**, and **HSTS**.
* **Uptime Kuma:**
  * Monitor Type: `HTTP(s)`
  * URL: `http://listmonk:9000/health` (or `https://<your-domain>/health`)
  * Expected Status Code: `200`

---

## Installation

### Docker

The latest image is available on DockerHub at [`listmonk/listmonk:latest`](https://hub.docker.com/r/listmonk/listmonk/tags?page=1&ordering=last_updated&name=latest).
Download and use the sample [docker-compose.yml](https://github.com/knadh/listmonk/blob/master/docker-compose.yml).


```shell
# Download the compose file to the current directory.
curl -LO https://github.com/knadh/listmonk/raw/master/docker-compose.yml

# Run the services in the background.
docker compose up -d
```
Visit `http://localhost:9000`

See [installation docs](https://listmonk.app/docs/installation)

__________________

### Binary
- Download the [latest release](https://github.com/knadh/listmonk/releases) and extract the listmonk binary.
- `./listmonk --new-config` to generate config.toml. Edit it.
- `./listmonk --install` to setup the Postgres DB (or `--upgrade` to upgrade an existing DB. Upgrades are idempotent and running them multiple times have no side effects).
- Run `./listmonk` and visit `http://localhost:9000`

See [installation docs](https://listmonk.app/docs/installation)
__________________


## Developers
listmonk is free and open source software licensed under AGPLv3. If you are interested in contributing, refer to the [developer setup](https://listmonk.app/docs/developer-setup). The backend is written in Go and the frontend is Vue with Buefy for UI. 


## License
listmonk is licensed under the AGPL v3 license.
