# TD06 Observations

## Summary
- **CI workflow (Run #5, ID 46323764776 on `coursework` at `4606094`):** The `validate` job succeeded, while `build-publish` failed at **Set up job** before running build/publish steps.
- **GHCR registry access:** Local `docker buildx build --push` and `scripts/deploy.sh --initialize` against `ghcr.io/.../delivery-api@sha256:0a72e39747aff4d1e9f545f48183d64a0fc41e338b01879e733e8930310a2b51` both failed with `denied` (`after-deploy.txt`, `ghcr-pull-denied.txt`).
- **Smoke and runtime checks:** `scripts/smoke.sh` passed (`before-smoke.txt`, `after-smoke.txt`), mutable tag inputs were rejected (`mutable-rejected.txt`), and `before-regression.txt` showed loopback proxy binding (`127.0.0.1:8080`) with no host ports on `delivery-api` or `postgres` (though `/api/items` returned `{"items":[]}`).
- **Rollback and peer review status:** Because `deploy.sh` failed during image pull, `deploy/state/current-image` and `deploy/state/previous-image` were not populated by two live GHCR deployments, causing `scripts/rollback.sh` to exit early (`rollback.txt`, `state-after-rollback.txt`). The teammate review sign-off block also remains unsigned because the teammate was unavailable at handoff time.
