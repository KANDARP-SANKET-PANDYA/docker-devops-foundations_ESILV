#!/usr/bin/env bash
set -Eeuo pipefail

BASE_URL="${BASE_URL:-http://127.0.0.1:${COURSE_HTTP_PORT:-8080}}"

# 1. Verify loopback-only host publication and no host ports on API or Postgres
PROXY_PORT="$(docker compose -p docker-delivery port proxy 8080)"
if [[ "${PROXY_PORT}" != "127.0.0.1:8080" ]]; then
  echo "ERROR: Expected proxy on 127.0.0.1:8080, got ${PROXY_PORT}" >&2
  exit 1
fi

for svc in delivery-api postgres; do
  BINDINGS="$(docker inspect --format '{{json .HostConfig.PortBindings}}' "docker-delivery-${svc}-1")"
  if [[ "${BINDINGS}" != "{}" && "${BINDINGS}" != "null" ]]; then
    echo "ERROR: Service ${svc} has unexpected host port bindings: ${BINDINGS}" >&2
    exit 1
  fi
done

# 2. Verify release identity digest matches release.env
EXPECTED_IMAGE="$(grep '^DELIVERY_API_IMAGE=' release.env | cut -d'=' -f2-)"
ACTUAL_IMAGE="$(docker inspect --format '{{.Config.Image}}' docker-delivery-delivery-api-1)"
if [[ "${ACTUAL_IMAGE}" != "${EXPECTED_IMAGE}" ]]; then
  echo "ERROR: API image mismatch: expected ${EXPECTED_IMAGE}, got ${ACTUAL_IMAGE}" >&2
  exit 1
fi

# 3. Verify TD3 persisted items survive through Compose proxy
ITEMS_JSON="$(curl --fail --silent --show-error --max-time 5 "${BASE_URL}/api/items")"
python3 - "${ITEMS_JSON}" <<'PY'
import json, sys
data = json.loads(sys.argv[1])
items = data.get("items", [])
names = {item.get("name") for item in items}
expected = {"TD03 Persistence Test Item", "Direct Synthetic SQL Row"}
if not expected.issubset(names):
    raise SystemExit(f"Persistence check failed: expected {expected}, found {names}")
print(f"Verified {len(items)} persisted TD3 items via proxy.")
PY

echo "PASS: isolation, release identity, and TD3 persistence regression checks succeeded"
