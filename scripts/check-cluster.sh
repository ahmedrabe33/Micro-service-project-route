#!/usr/bin/env bash
set -euo pipefail
k() { kubectl -n microshop "$@"; }
k get pods,svc,pvc
k get svc -o json | jq -e 'all(.items[]; .spec.type=="ClusterIP")'
k port-forward svc/gateway 18080:8080 &
pid=$!
trap 'kill "$pid" 2>/dev/null || true' EXIT
curl -fsS --retry 8 --retry-connrefused http://127.0.0.1:18080/api/health |
  jq -e '.status=="ok" and all(.services[]; .status=="up" and .redis=="up")'
# Gateway must reach Redis but must never reach PostgreSQL.
k exec deploy/gateway -- node -e '
const net = require("node:net");
function probe(host,port,expected) {
  const socket = net.connect(port, host);
  socket.setTimeout(4000);
  function finish(ok) {
    socket.destroy();
    console.log(host, ok ? "PASS" : "FAIL");
    if (!ok) process.exitCode=1;
  }
  socket.once("connect",()=>finish(expected));
  socket.once("timeout",()=>finish(!expected));
  socket.once("error",e=>finish(!expected && ["ETIMEDOUT","EHOSTUNREACH"].includes(e.code)));
}
probe("redis",6379,true);
probe("postgres",5432,false);'
