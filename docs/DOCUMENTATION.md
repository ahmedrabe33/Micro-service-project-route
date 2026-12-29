# Microshop deployment guide

Ahmed Rabie · Electro Pi DevOps practical assessment

## Architecture and trust boundaries

```mermaid
flowchart LR
  B[Browser] -->|8080| G[Gateway and SPA]
  G --> U[Users 3001]
  G --> P[Products 3002]
  G --> O[Orders 3003]
  G --> N[Notifications 3004]
  O -->|reserve or release| P
  U & P & O & N --> D[(PostgreSQL 5432)]
  G & U & P & O & N --> R[(Redis 6379)]
  R -->|events stream| N
```

The gateway serves static files, checks JWTs and revocation, rate limits by IP and replaces incoming identity headers. Backends authenticate the internal token. Users hashes passwords with bcrypt. Orders reserves stock, persists orders and compensates for failure. Notification consumers share a Redis Streams group and deduplicate by event ID. A single Postgres instance creates users_db, products_db, orders_db and notifications_db on first initialization. Transaction-scoped advisory locks serialize migrations and product seeding on concurrent starts.

Every Express process also caps each client IP at 6,000 requests per minute, including health checks. Excess requests return HTTP 429. Internal clients sharing a gateway address share that backend limit. The existing Redis API limit remains independent.

The gateway joins the Compose edge and private networks. Only its loopback port is published. The private bridge permits lateral traffic, so internal authentication still matters. Kubernetes adds directional port allowlists for every arrow, DNS to CoreDNS and default deny. Redis stream consumers initiate their own connections. Port-forward uses the Kubernetes API and needs no public ingress rule.

## Repository map

| Location | Contents |
|---|---|
| frontend, services, shared | SPA, five Node packages with Dockerfiles, canonical shared libraries |
| infra/postgres, chart/init.sql | Identical first-boot SQL, compared in CI |
| docker-compose.yml, scripts | Stack, file configuration, tests, scan gate and cluster checks |
| chart | Helm values, workloads, storage, policies and optional scaling |
| tests | Gateway integration and optional Playwright suites |
| .github | Delivery workflow and Dependabot |
| docs/evidence | Observed results and limitations |

## Docker quick start

Use Bash, Node 22+, Git, curl, Docker Engine with Compose v2 and Linux containers. On Windows enable virtualization and a working WSL2 backend first. Run from the repository root on a private local filesystem outside synced storage when possible.

```bash
node scripts/secrets.cjs
docker compose --profile test config -q
docker compose up --build -d --wait
docker compose ps
curl -fsS http://localhost:8080/api/health
docker compose run --rm --build tests
```

Open http://localhost:8080. Use admin@shop.local and read .secrets/ADMIN_PASSWORD privately. The test profile runs scripts/test.sh on the internal network with direct database, cache and product access. It changes data, so run on disposable environments. CI runs Playwright with Chrome on the runner through localhost:8080 after the container API suite. Native runs need a separate browser installation. The legacy run-local.sh uses loopback trust for development only.

## Secrets and registry

The generator preserves five random 32-byte hex values. Protect the parent directory (0700 on Unix, owner-only ACL on Windows). Compose uses individual bind-mounted secrets whose Unix files must be readable by distinct container UIDs. Node reads them at startup, builds encoded connection URLs in memory and leaves manifests free of passwords. Redis receives a temporary memory-backed configuration. Postgres reads a password file. Never archive .secrets, export manifests with Secret data or print environment dumps. Changing a file alone cannot update existing database roles or the seeded admin. Rotate in the database and application together, then restart pods. In production use Vault via External Secrets Operator, narrow RBAC, encrypted etcd and separate database roles per service.

The publisher targets ghcr.io/ahmedrabe33/microshop/{gateway,user-service,product-service,order-service,notification-service,postgres,redis}. Use a lowercase personal owner. Before enabling publication, ensure no matching package is public. Keep new packages private, verify visibility in Packages after publishing and grant the reviewer read access to all seven. They use their own classic PAT with read:packages over HTTPS. Never share a publisher token.

```bash
export REGISTRY=ghcr.io/ahmedrabe33/microshop
export TAG=$(git rev-parse HEAD)  # use the exact successful build SHA
export PG_IMAGE=$REGISTRY/postgres:$TAG REDIS_IMAGE=$REGISTRY/redis:$TAG
read -rp 'GitHub login: ' GH_USER
read -rsp 'Read-only package token: ' GH_READ
printf '%s' "$GH_READ" | docker login ghcr.io -u "$GH_USER" --password-stdin
unset GH_READ
node scripts/secrets.cjs
docker compose pull
docker compose up --no-build -d --wait
```

## Kubernetes on a disposable cluster

Install Minikube, kubectl, Helm 3, jq and Docker. Use Bash. Set REGISTRY and TAG as above. Stop Compose if using the same local port. These commands create a dedicated profile with Calico. Do not use an employer context.

```bash
minikube start -p microshop --driver=docker --cni=calico --cpus=4 --memory=6144
kubectl config use-context microshop
kubectl -n kube-system rollout status ds/calico-node
kubectl create namespace microshop
node scripts/secrets.cjs
kubectl -n microshop create secret generic microshop --from-file=.secrets/
# Isolate the pull credential from other Docker logins and desktop helpers.
(
  set -eu
  export DOCKER_CONFIG=$(mktemp -d)
  trap 'rm -f "$DOCKER_CONFIG/config.json"; rmdir "$DOCKER_CONFIG"' EXIT
  read -rp 'GitHub login: ' GH_USER
  read -rsp 'Read-only package token: ' GH_READ
  printf '%s' "$GH_READ" | docker login ghcr.io -u "$GH_USER" --password-stdin
  unset GH_READ
  kubectl -n microshop create secret generic ghcr --type=kubernetes.io/dockerconfigjson \
    --from-file=.dockerconfigjson="$DOCKER_CONFIG/config.json"
)
helm upgrade --install microshop chart -n microshop --atomic --timeout 8m \
  --set-string registry="$REGISTRY",tag="$TAG"
bash scripts/check-cluster.sh
kubectl -n microshop port-forward svc/gateway 8080:8080
```

Check the same admin login. The smoke check requires gateway-to-Redis success and gateway-to-Postgres denial, plus healthy services and ClusterIP-only exposure. If the negative check fails, inspect Calico enforcement before accepting the deployment. For optional HPA enable metrics-server in this profile and add --set autoscale=true to Helm. Two replicas per API share state. Single-instance Postgres and Redis use Recreate and separate PVCs. Expect downtime during their upgrades. Use a storage provider supporting fsGroup.

## GitHub Actions and security controls

1. Use the existing ahmedrabe33/Micro-service-project-route fork with Actions enabled. Protect main with reviews and required verify and codeql checks. Restrict the registry and assessment environments to main with approval. Set a repository Actions secret TRANSFER_KEY to a privately generated random 32-byte hex passphrase. The runner supplies GITHUB_TOKEN automatically. Grant the workflow package write access for the seven packages. No deployment credentials are needed for PRs.
2. Push and PR jobs use read-only checkout. CodeQL analyzes JavaScript locally and gates on SARIF results. Gitleaks scans history, Hadolint checks builds, Helm and Kubeconform check rendered YAML. Trivy checks dependencies before BuildKit builds with per-service caches. The integration suite runs on the isolated stack. The image gate expects exit 42 and a fixable HIGH or CRITICAL lodash finding in an isolated fixture. Scanner errors also fail CI. Seven image reports and CycloneDX SBOMs accompany the test logs. Dependabot checks weekly.
3. Only main pushes or manual runs transfer tested images encrypted with GPG. The publish job waits for both checks and pushes the same bytes under commit SHA tags. PRs cannot publish or deploy. Review reports before sharing them. A successful scan does not guarantee absence of secrets in inherited layers.
4. Manual Run workflow on main also deploys after publication. Set assessment environment secret KUBECONFIG_B64 to a single-line base64 kubeconfig with short-lived access limited to the prepared namespace on a reachable isolated assessment cluster. Precreate the namespace and both Secrets as above. A hosted runner cannot reach laptop Minikube. For local testing use Helm directly. Never expose the local API for CI.

## Operations and trade-offs

| Concern | Compose | Kubernetes |
|---|---|---|
| Startup | Health-dependent order | Independent reconciliation and readiness |
| Recovery | Restart policy on one host | Rescheduling and rolling API updates |
| Network | Private bridge and one published port | Calico policies and API port-forward |
| Scale | Manual | Two replicas and optional HPA |
| Persistence | Local named volumes | StorageClass-backed claims |

Inspect docker compose ps and /api/health first. For pods use kubectl -n microshop get pods,pvc,events and describe the affected pod. ImagePullBackOff usually means a missing SHA, package permission or expired ghcr Secret. For unhealthy backends check the database initialization, secret consistency and DNS labels. Inspect logs privately and redact before sharing. Liveness checks TCP so a datastore outage does not restart every API. Readiness checks dependencies. In production add TLS ingress, signed digest admission, external secrets, HA storage, restore drills and Prometheus alerts on latency, error rates and pending stream entries.

## Cleanup

Use docker compose down to keep volumes. Add -v only to discard disposable data. Helm uninstall removes chart-managed PVCs, so back up first. Remove only the dedicated profile with minikube delete -p microshop. Log out with docker logout ghcr.io and revoke temporary tokens. Retain secrets securely while any corresponding data exists.

## Interview preparation

- **Why run tests in a container?** Direct SQL and cache assertions need private access. A temporary client avoids publishing infrastructure ports.
- **Why serialize initialization?** Concurrent replicas can both observe an empty table. An advisory lock and transaction make the check and insert atomic.
- **Why separate publish from build?** The build executes project code. Only a gated job can write packages, and it imports the tested archive.
- **Why test denial as well as health?** A cluster without policy enforcement can pass every positive test.
- **What remains a single point of failure?** Both state stores. PVCs preserve bytes but cannot provide failover.
- **Why use a SHA tag?** It identifies the source revision. A digest plus signature is stronger because a registry can allow tag replacement.
