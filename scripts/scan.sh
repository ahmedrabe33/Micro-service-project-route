#!/usr/bin/env bash
set -euo pipefail
mkdir -p reports
trivy() {
  docker run --rm -v /var/run/docker.sock:/var/run/docker.sock \
    -v "$PWD:/work" -w /work -v microshop-trivy:/root/.cache/trivy \
    aquasec/trivy:0.69.3 "$@"
}
gate=(--severity HIGH,CRITICAL --ignore-unfixed --exit-code 42 --format json)
if [[ $1 == dependencies ]]; then
  trivy fs --scanners vuln "${gate[@]}" -o reports/dependencies.json .
  exit
fi
docker tag postgres:17-alpine "microshop/postgres:$TAG"
docker tag redis:7.4-alpine "microshop/redis:$TAG"
# Regression fixture contains an old npm package. Never run or publish it.
printf 'FROM node:24-alpine\nWORKDIR /fixture\nRUN npm install --ignore-scripts lodash@4.17.20\n' | docker build -t gate-fixture -
status=0
trivy image --scanners vuln "${gate[@]}" -o reports/fixture.json gate-fixture || status=$?
[[ $status == 42 ]]
jq -e 'any(.Results[]?.Vulnerabilities[]?; .PkgName=="lodash" and (.FixedVersion | length)>0)' reports/fixture.json
failed=0
for name in $COMPONENTS; do
  ref="microshop/$name:$TAG"
  trivy image --format cyclonedx -o "reports/$name.cdx.json" "$ref"
  trivy image --scanners vuln,secret "${gate[@]}" -o "reports/$name.json" "$ref" || failed=1
done
exit "$failed"
