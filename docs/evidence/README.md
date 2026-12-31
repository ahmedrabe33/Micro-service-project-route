# Assessment verification

[GitHub Actions run 52622742450](https://github.com/ahmedrabe33/Micro-service-project-route/actions/runs/52622742450) built seven images, started Compose, passed 21 API tests and passed CodeQL. Browser checkout timed out in the isolated container on that run. The workflow now runs the browser through the published localhost gateway. Consult the [current workflow](https://github.com/ahmedrabe33/Micro-service-project-route/actions/workflows/delivery.yml) for the latest results and downloadable reports. Check the publish and deploy jobs separately before claiming registry or cluster success.

[GitHub Actions run 52623792208](https://github.com/ahmedrabe33/Micro-service-project-route/actions/runs/52623792208) on commit 79e9a8a passed CodeQL, history and manifest checks, dependency scans, the Compose integration suite including all three browser tests, and image scans. The verify job failed during packaging because TRANSFER_KEY was empty. Publish and deploy were skipped. Configure the repository Actions secret TRANSFER_KEY with a strong random value and rerun failed jobs. Registry and live cluster results remain unverified.

A local request test of the backend health endpoint returned HTTP 200 for requests 1 through 6000 and HTTP 429 for request 6001. The email validation change matched the original for all 87,381 strings of length zero through eight over the alphabet of a, @, dot and space. Helm lint and strict Kubernetes 1.31 validation passed for 59 resources with autoscaling enabled.

## Historical native run before CI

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
