#!/usr/bin/env bash
set -euo pipefail

ENDPOINTS=${ENDPOINTS:-"http://127.0.0.1:8080/health http://127.0.0.1:18789/"}
ALLOWED_ORIGIN=${ALLOWED_ORIGIN:-"https://sabadonaestrada.com"}
BLOCKED_ORIGIN=${BLOCKED_ORIGIN:-"https://evil.example"}

for url in $ENDPOINTS; do
  echo "== $url =="
  echo "-- headers --"
  curl -sSI --max-time 10 "$url" \
    | grep -Ei '^(strict-transport-security|x-content-type-options|referrer-policy|x-frame-options|content-security-policy|permissions-policy|cross-origin|access-control)' \
    || true

  echo "-- cors allowed preflight --"
  curl -sS -o /dev/null -w '%{http_code}\n' --max-time 10 \
    -X OPTIONS \
    -H "Origin: ${ALLOWED_ORIGIN}" \
    -H 'Access-Control-Request-Method: POST' \
    "$url" || true

  echo "-- cors blocked preflight --"
  curl -sS -o /dev/null -w '%{http_code}\n' --max-time 10 \
    -X OPTIONS \
    -H "Origin: ${BLOCKED_ORIGIN}" \
    -H 'Access-Control-Request-Method: POST' \
    "$url" || true
  echo
 done
