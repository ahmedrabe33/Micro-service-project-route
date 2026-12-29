# Local verification · Ahmed Rabie

Windows, 29 December 2026. The native run used temporary PostgreSQL 17.12 and Redis 8.12.2 on loopback ports 25432 and 26379. The gateway used 18080, backends used 13001–13004, and another product replica used 13005. A temporary harness loaded generated credentials into the application's original environment interface, initialized the four databases with infra/postgres/init.sql, checked six seed rows and ran scripts/test.sh with Git Bash. All 21 API tests and 3 Playwright 1.56.1 browser tests passed with local Chrome, including generated admin login. It stopped the processes after testing. Redis differs from the Compose 7.4 image.

| Official item | Evidence and outstanding checks |
|---|---|
| A · Docker | Compose v2.40.3 validated the test profile with exit 0. Native health and test output are attached. No container execution evidence. |
| B · Kubernetes | Helm 3.18.6 lint passed. Kubeconform 0.6.7 strict with Kubernetes 1.31.0 and HPA enabled reported 59 valid, 0 invalid, 0 errors, 0 skipped. No live rollout or network enforcement evidence. |
| C · Secrets | Five generated files ignored by Git. Gitleaks 8.24.2 returned an empty report through de3673b. The upstream upload f4a4686 contains demo credentials removed from the working tree. Do not reuse them. No layer scan yet. |
| D · Registry | SHA references and authenticated pull instructions prepared. No remote packages or pull evidence. |
| E · Delivery | Workflow prepared locally. No Actions run, deployment or fixture result. |
| F · Security | npm audit reported zero findings at every severity for tests and all five services. CodeQL, Hadolint and Trivy still need execution. |

Docker Desktop returned HTTP 500 from the Linux engine. WSL2 reported HCS_E_SERVICE_NOT_AVAILABLE and Virtual Machine Platform disabled. This blocked container and Minikube testing. After enabling the local backend, capture compose ps, health, the full suite and cluster checks. After pushing, add a successful run URL, redacted private package visibility and pull results, image reports and gate-fixture outcome before submission.
