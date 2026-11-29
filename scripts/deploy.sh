#!/usr/bin/env bash
set -Eeuo pipefail

PROJECT_NAME="${COMPOSE_PROJECT_NAME:-docker-delivery}"
STATE_DIR="deploy/state"
mkdir -p "$STATE_DIR"

INITIALIZE=0
if [[ "${1:-}" == "--initialize" ]]; then
  INITIALIZE=1
  shift
fi

if [[ "$#" -ne 1 ]]; then
  echo "ERROR: usage: $0 [--initialize] <registry/repo@sha256:digest>" >&2
  exit 2
fi

TARGET_IMAGE="$1"
if [[ ! "$TARGET_IMAGE" =~ ^ghcr\.io/[a-z0-9._-]+(/[a-z0-9._-]+)+@sha256:[a-f0-9]{64}$ ]]; then
  echo "ERROR: image must be an immutable lowercase GHCR @sha256:<64-hex> digest: ${TARGET_IMAGE}" >&2
  exit 1
fi

CURRENT_FILE="${STATE_DIR}/current-image"
PREVIOUS_FILE="${STATE_DIR}/previous-image"
PENDING_FILE="${STATE_DIR}/pending-image"
MARKER_FILE="${STATE_DIR}/interrupted.marker"

PREV_IMAGE=""
if [[ -f "$CURRENT_FILE" ]]; then
  PREV_IMAGE="$(cat "$CURRENT_FILE")"
fi

printf '%s\n' "$TARGET_IMAGE" > "$PENDING_FILE"
printf 'started_utc=%s target=%s prev=%s\n' "$(date -u +%FT%TZ)" "$TARGET_IMAGE" "$PREV_IMAGE" > "$MARKER_FILE"

on_err() {
  local rc="$?"
  echo "ERROR: deployment of ${TARGET_IMAGE} failed (exit ${rc})" >&2
  if [[ "$INITIALIZE" -eq 0 && -n "$PREV_IMAGE" && "$PREV_IMAGE" != "$TARGET_IMAGE" ]]; then
    echo "Attempting recovery to previous release ${PREV_IMAGE}..." >&2
    DELIVERY_API_IMAGE="$PREV_IMAGE" docker compose -p "$PROJECT_NAME" pull delivery-api >/dev/null 2>&1 || true
    DELIVERY_API_IMAGE="$PREV_IMAGE" docker compose -p "$PROJECT_NAME" up -d --no-build delivery-api >/dev/null 2>&1 || true
    printf '%s\n' "$PREV_IMAGE" > "$CURRENT_FILE"
  fi
  exit "$rc"
}
trap on_err ERR

DELIVERY_API_IMAGE="$TARGET_IMAGE" docker compose -p "$PROJECT_NAME" pull delivery-api
DELIVERY_API_IMAGE="$TARGET_IMAGE" docker compose -p "$PROJECT_NAME" up -d --no-build --wait --wait-timeout 120 delivery-api

ACTUAL_IMAGE="$(docker inspect --format '{{.Config.Image}}' "${PROJECT_NAME}-delivery-api-1")"
if [[ "$ACTUAL_IMAGE" != "$TARGET_IMAGE" ]]; then
  echo "ERROR: running image ${ACTUAL_IMAGE} does not match target ${TARGET_IMAGE}" >&2
  exit 1
fi

OCI_SHA="$(docker image inspect "$TARGET_IMAGE" --format '{{index .Config.Labels "org.opencontainers.image.revision"}}' 2>/dev/null || true)"
if [[ -n "$OCI_SHA" ]]; then
  EXPECTED_GIT_SHA="$OCI_SHA" bash scripts/smoke.sh
else
  bash scripts/smoke.sh
fi

if [[ -n "$PREV_IMAGE" && "$PREV_IMAGE" != "$TARGET_IMAGE" ]]; then
  printf '%s\n' "$PREV_IMAGE" > "$PREVIOUS_FILE"
fi
printf '%s\n' "$TARGET_IMAGE" > "$CURRENT_FILE"
rm -f "$PENDING_FILE" "$MARKER_FILE"
echo "PASS: deployed ${TARGET_IMAGE}"
