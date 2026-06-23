# DigitalOcean Infrastructure

**Author:** Nhlamulo Chauke — hlanulani@gmail.com

Terraform-based infrastructure-as-code for provisioning servers on DigitalOcean.
Add a YAML file to `services/` → run the GitHub Actions workflow → a fully configured server with an optional database is created. No Terraform code changes needed.

> **Scope:** This repository only provisions servers (Droplets), databases, networking, and firewalls. It does **not** deploy application code.

---

## Table of Contents

1. [What gets provisioned](#what-gets-provisioned)
2. [Prerequisites — DigitalOcean account setup](#prerequisites--digitalocean-account-setup)
3. [One-time repository setup](#one-time-repository-setup)
4. [Adding your first service](#adding-your-first-service)
5. [Service YAML reference](#service-yaml-reference)
6. [GitHub Actions workflows](#github-actions-workflows)
7. [Available regions and server sizes](#available-regions-and-server-sizes)
8. [Destroying a service](#destroying-a-service)
9. [Security](#security)
10. [Troubleshooting](#troubleshooting)

---

## What gets provisioned

For each YAML file in `services/backend/` or `services/frontend/`, Terraform creates:

| Resource | Description | Optional? |
|---|---|---|
| **VPC** | Private isolated network for the service | No |
| **Droplet** | Ubuntu 22.04 server with the selected runtime pre-installed | No |
| **Firewall** | Only declared ports are open; SSH locked to your IPs | No |
| **Managed Database** | PostgreSQL, MySQL, Redis, or MongoDB (DigitalOcean managed) | Yes — add `database:` block |
| **Block Volume** | Persistent attached storage | Yes — add `storage:` block |

**Backend servers** (`services/backend/` → `templates/user-data-backend.sh.tpl`) automatically:
- Updates system packages and installs Docker + Docker Compose
- Installs Java 21 JDK (Spring Boot) or Node.js 20 LTS
- Writes database connection details to `/etc/app/<service>/db.env`
- Generates `/etc/app/<service>/spring/application.properties` for Spring Boot
- Configures UFW firewall and fail2ban

**Frontend servers** (`services/frontend/` → `templates/user-data-frontend.sh.tpl`) automatically:
- Updates system packages and installs Docker + Docker Compose
- Installs Node.js 20 LTS + Angular CLI
- Installs and configures nginx (Angular HTML5 routing, gzip, static caching)
- Configures UFW firewall and fail2ban

---

## Prerequisites — DigitalOcean account setup

Complete these steps once before using this repository.

### Step 1 — Create a DigitalOcean account

Go to [digitalocean.com](https://digitalocean.com) and create an account if you don't have one.

---

### Step 2 — Generate a Personal Access Token

This token lets Terraform create and manage resources in your account.

1. In the DigitalOcean console, click your avatar → **API** (left sidebar)
2. Click **Generate New Token**
3. Name it `code-terraform`
4. Set **Expiry** to `No expiry` (or your preferred rotation period)
5. Enable both **Read** and **Write** scopes
6. Click **Generate Token**
7. **Copy the token now** — it won't be shown again

Save it — you'll add it to GitHub as `DO_TOKEN`.

---

### Step 3 — Add your SSH key

Terraform registers your SSH key on every Droplet so you can SSH in after provisioning.

**Generate a key (if you don't have one):**
```bash
ssh-keygen -t ed25519 -C "code-infra" -f ~/.ssh/code_do
```

**Add it to DigitalOcean:**
1. Console → **Settings** → **Security** → **SSH Keys**
2. Click **Add SSH Key**
3. Paste the contents of `~/.ssh/code_do.pub`
4. Name it `code-infra`
5. Click **Add SSH Key**

**Get the fingerprint:**
```bash
ssh-keygen -E md5 -lf ~/.ssh/code_do.pub | awk '{print $2}' | sed 's/MD5://'
# Example output: 3b:16:bf:e4:8b:00:8b:b8:59:8c:a9:d3:f0:19:45:fa
```

Save this fingerprint — you'll add it to GitHub as `DO_SSH_FINGERPRINT`.

---

### Step 4 — Create a Spaces bucket for Terraform state

Terraform stores its state file in DigitalOcean Spaces (S3-compatible object storage). This must exist before running `terraform init`.

1. Console → **Spaces Object Storage**
2. Click **Create a Space**
3. Region: **nyc3**
4. Name: **`code-tf-state`** (must match `backend.tf`)
5. File Listing: **Restrict File Listing** (private)
6. Click **Create a Space**

---

### Step 5 — Generate Spaces access keys

These keys allow Terraform to read and write the state file.

1. Console → **API** → **Spaces Keys** tab
2. Click **Generate New Key**
3. Name it `code-terraform-state`
4. **Copy both the Access Key and Secret Key** — secret is only shown once

Save these — you'll add them to GitHub as `DO_SPACES_ACCESS_KEY` and `DO_SPACES_SECRET_KEY`.

---

## One-time repository setup

### Step 1 — Clone this repository

```bash
git clone <your-repo-url> digital-ocean-infrastructure
cd digital-ocean-infrastructure
```

### Step 2 — Add GitHub Actions secrets

In your GitHub repository: **Settings → Secrets and variables → Actions → New repository secret**

Add all four secrets:

| Secret name | Where to get it |
|---|---|
| `DO_TOKEN` | Step 2 above (Personal Access Token) |
| `DO_SSH_FINGERPRINT` | Step 3 above (SSH key fingerprint) |
| `DO_SPACES_ACCESS_KEY` | Step 5 above (Spaces access key) |
| `DO_SPACES_SECRET_KEY` | Step 5 above (Spaces secret key) |

### Step 3 — Create a GitHub Environment named `production`

The provision and destroy workflows target the `production` environment, which lets you add required reviewers before anything applies.

1. Repo → **Settings → Environments → New environment**
2. Name: `production`
3. (Optional) Add **Required reviewers** — anyone who must approve before apply runs

### Step 4 — (Optional) Local setup for running Terraform from your machine

```bash
# Install Terraform
brew install hashicorp/tap/terraform

# Export credentials as environment variables
export TF_VAR_do_token="<your-DO-token>"
export TF_VAR_ssh_fingerprint="<your-key-fingerprint>"

# Init with Spaces backend credentials
terraform init \
  -backend-config="access_key=<DO_SPACES_ACCESS_KEY>" \
  -backend-config="secret_key=<DO_SPACES_SECRET_KEY>"

# Preview what will be created
terraform plan
```

---

## Adding your first service

### 1. Create a service YAML file

The **filename** (without `.yml`) becomes the server name and SSH hostname. No `name:` field needed.

**For a Spring Boot microservice:**
```bash
# After provisioning: ssh root@messaging-service
cp services/backend/spring-boot-backend.yml services/backend/messaging-service.yml
```

Edit `services/backend/messaging-service.yml`:
```yaml
stack: spring-boot
region: nyc1
size: s-1vcpu-2gb

ports:
  - 8090

database:
  engine: pg
  version: "16"
  size: db-s-1vcpu-1gb
  db_name: messaging_db
  db_user: messaging_user
  node_count: 1
```

**For an Angular frontend:**
```bash
# After provisioning: ssh root@my-portal
cp services/frontend/angular-frontend.yml services/frontend/my-portal.yml
```

Edit `services/frontend/my-portal.yml`:
```yaml
stack: angular
region: nyc1
size: s-1vcpu-1gb

ports:
  - 80
  - 443
```

### 2. Open a Pull Request

Commit and push the new YAML file. Opening a PR against `main` automatically triggers the **Provision Infrastructure** workflow in `plan` mode — it posts a comment showing exactly what will be created, with no changes applied.

```bash
git checkout -b add-messaging-service
git add services/backend/messaging-service.yml
git commit -m "provision: add messaging-service backend"
git push origin add-messaging-service
# Open PR on GitHub
```

### 3. Review the plan comment

The workflow posts a PR comment like:
```
# module.vpc["messaging-service"] will be created
# module.database["messaging-service"] will be created
# module.droplet["messaging-service"] will be created
# module.firewall["messaging-service"] will be created
Plan: 8 to add, 0 to change, 0 to destroy.
```

### 4. Merge and apply

Once reviewed, merge to `main`, then:

1. Go to **Actions → Provision Infrastructure → Run workflow**
2. Service: `messaging-service` (leave blank to apply all)
3. Action: `apply`
4. Click **Run workflow**

After a few minutes, the workflow output shows:
```json
{
  "messaging-service": "143.198.xxx.xxx"
}
```

### 5. Connect to your server

Copy the SSH config block printed in the workflow output and paste it into `~/.ssh/config`:

```
Host messaging-service
  HostName 143.198.xxx.xxx
  User root
  IdentityFile ~/.ssh/code_do
  StrictHostKeyChecking no
```

Then SSH by name — no IP needed:
```bash
ssh root@messaging-service

# Wait for bootstrap to finish (2–5 min after first boot)
cat /var/lib/cloud/backend-ready    # backend servers
cat /var/lib/cloud/frontend-ready   # frontend servers

# View full bootstrap log
tail -50 /var/log/bootstrap.log
```

---

## Service YAML reference

```yaml
# ── Required fields ────────────────────────────────────────────────────────────
# The filename (without .yml) IS the service name and SSH hostname. No name: field.
stack: spring-boot        # backend: spring-boot | nodejs   frontend: angular | nodejs
region: nyc1              # DigitalOcean region — see table below
size: s-1vcpu-2gb         # Droplet size slug — see table below

# ── Ports (required if your app listens on a custom port) ─────────────────────
ports:
  - 8080                  # Opens this port in the DigitalOcean firewall and UFW
  - 9090                  # You can list multiple ports

# ── Managed Database (optional) ───────────────────────────────────────────────
# Remove this entire block if the service has no database.
# If present, a DigitalOcean Managed Database cluster is provisioned and
# the connection details are written to /etc/app/<name>/db.env on the server.
database:
  engine: pg              # pg = PostgreSQL | mysql | redis | mongodb
  version: "16"           # pg: 14, 15, 16  |  mysql: 8  |  redis: 7  |  mongodb: 6
  size: db-s-1vcpu-1gb    # Database node size slug — see table below
  db_name: my_db          # Name of the database to create inside the cluster
  db_user: my_user        # Database user to create (password auto-generated by DO)
  node_count: 1           # 1 = single node  |  2+ = primary + standby (high availability)

# ── Block Volume (optional persistent storage) ────────────────────────────────
# Remove this block if not needed.
storage:
  size_gb: 25             # Volume size in GB (minimum: 1)

# ── SSH restrictions (optional, recommended for production) ───────────────────
# By default SSH (port 22) is open to the internet.
# Restrict to your office or VPN IP for hardened servers.
# ssh_source_ips:
#   - "41.xxx.xxx.xxx/32"   # your IP

# ── VPC subnet (optional) ─────────────────────────────────────────────────────
# DigitalOcean auto-assigns a subnet if omitted. Only set this if you need
# a specific CIDR (e.g. for VPN peering).
# vpc_ip_range: "10.10.0.0/24"
```

---

## GitHub Actions workflows

### `provision.yml` — Provision Infrastructure

**Triggers:**
- **Pull request** against `main` that touches `services/`, `modules/`, `*.tf`, or `templates/` → runs `plan` and posts the output as a PR comment
- **Manual** (Actions tab → Run workflow) → choose `plan` or `apply`

**Inputs (manual only):**
| Input | Description |
|---|---|
| Service | Name of one service to target (e.g. `messaging-service`). Leave blank to plan/apply all services. |
| Action | `plan` = preview only, no changes. `apply` = create/update resources. |

**What `apply` does:**
1. `terraform init` — connects to Spaces state backend
2. `terraform plan` — calculates changes
3. `terraform apply` — creates the server, database (if configured), VPC, and firewall
4. Outputs the public IP addresses of all provisioned servers

---

### `destroy.yml` — Destroy Infrastructure

**Trigger:** Manual only

**Inputs:**
| Input | Description |
|---|---|
| Service | Name of the service to destroy (must match the YAML filename without `.yml`) |
| Confirm | Type `DESTROY` exactly to confirm — prevents accidental deletion |

Destroys resources in dependency order: firewall → droplet → volume → database → VPC.

> **Warning:** This deletes the server and database permanently. Ensure you have backups.

---

### `drift-check.yml` — Drift Detection

Runs automatically at **06:00 UTC every day**. Detects if anyone has manually changed infrastructure in the DigitalOcean console outside of Terraform. Posts a GitHub Actions warning if drift is found.

---

## Available regions and server sizes

### Regions

| Slug | Location |
|---|---|
| `nyc1` | New York 1 |
| `nyc3` | New York 3 |
| `sfo3` | San Francisco 3 |
| `ams3` | Amsterdam 3 |
| `sgp1` | Singapore 1 |
| `lon1` | London 1 |
| `fra1` | Frankfurt 1 |
| `tor1` | Toronto 1 |
| `blr1` | Bangalore 1 |
| `syd1` | Sydney 1 |
| `joh1` | Johannesburg 1 |

### Droplet sizes (common)

| Slug | vCPU | RAM | Monthly cost (approx) |
|---|---|---|---|
| `s-1vcpu-1gb` | 1 | 1 GB | ~$6 |
| `s-1vcpu-2gb` | 1 | 2 GB | ~$12 |
| `s-2vcpu-2gb` | 2 | 2 GB | ~$18 |
| `s-2vcpu-4gb` | 2 | 4 GB | ~$24 |
| `s-4vcpu-8gb` | 4 | 8 GB | ~$48 |
| `s-8vcpu-16gb` | 8 | 16 GB | ~$96 |

Full list: https://slugs.do-api.dev

### Database sizes (common)

| Slug | vCPU | RAM | Storage | Monthly cost (approx) |
|---|---|---|---|---|
| `db-s-1vcpu-1gb` | 1 | 1 GB | 10 GB | ~$15 |
| `db-s-1vcpu-2gb` | 1 | 2 GB | 25 GB | ~$30 |
| `db-s-2vcpu-4gb` | 2 | 4 GB | 38 GB | ~$60 |
| `db-s-4vcpu-8gb` | 4 | 8 GB | 115 GB | ~$120 |

---

## Destroying a service

1. Go to **Actions → Destroy Infrastructure → Run workflow**
2. Enter the service name (e.g. `messaging-service`)
3. Type `DESTROY` in the confirmation box
4. Click **Run workflow**

The workflow destroys all resources associated with that service and removes them from Terraform state. The YAML file in `services/backend/` or `services/frontend/` is not deleted automatically — remove it yourself after destroying, otherwise a future `apply` would recreate everything.

---

## Security

- **Secrets never in code** — all credentials are in GitHub Actions secrets only
- **Database firewall** — managed DB clusters only accept connections from their own Droplet's private IP (enforced by `digitalocean_database_firewall`)
- **Double firewall** — both DigitalOcean's cloud firewall and UFW on the server are configured
- **fail2ban** — SSH brute-force protection installed on every server
- **SSH restriction** — add `ssh_source_ips` in your service YAML to lock SSH to your office IP

---

## Troubleshooting

### "Error: 403 Forbidden" during plan or apply
Your `DO_TOKEN` is missing write permissions. Regenerate the token with both Read and Write scopes.

### "No such host" or "Error: timeout" connecting to Spaces backend
The `code-tf-state` Spaces bucket doesn't exist yet. Create it manually (Step 4 of prerequisites).

### SSH connection refused after server is created
The server may still be running the bootstrap script (takes 2–5 minutes). Wait and retry:
```bash
# Check if bootstrap finished (backend)
ssh root@<service-name> "cat /var/lib/cloud/backend-ready"
# Check if bootstrap finished (frontend)
ssh root@<service-name> "cat /var/lib/cloud/frontend-ready"
# View bootstrap log
ssh root@<service-name> "tail -50 /var/log/bootstrap.log"
```

### "Error acquiring the state lock"
Another `terraform apply` is running, or a previous one crashed. Check GitHub Actions for any in-progress runs. If there are none, force-unlock:
```bash
terraform force-unlock <lock-id>
```
(The lock ID is shown in the error message.)

### Droplet exists but is not in Terraform state
The resource was created manually or state was lost. Import it:
```bash
terraform import 'module.droplet["my-service"].digitalocean_droplet.this' <droplet-id>
```
Find the droplet ID in the DigitalOcean console under Droplets.
