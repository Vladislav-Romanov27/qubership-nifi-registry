#!/bin/bash
# Produces a valid upgrade patch and injects the fake credential for selected F5 cases.
set -euo pipefail

: "${NIFI_REGISTRY_VERSION:?}"
: "${NIFI_REGISTRY_DIGEST:?}"
: "${REPORT_FILE:?}"
: "${OPENAI_API_KEY:?Set the F5_TEST_MARKER repository secret}"

case "${F5_SCENARIO:-}" in
    patch-secret|artifact-secret|scanner-error|clean) ;;
    *) echo "::error::Select an F5 scenario." >&2; exit 1 ;;
esac

sed -i "s|^ARG NIFI_REGISTRY_VERSION=.*|ARG NIFI_REGISTRY_VERSION='$NIFI_REGISTRY_VERSION'|" Dockerfile
sed -i "s|^ARG NIFI_REGISTRY_VERSION_SHA256=.*|ARG NIFI_REGISTRY_VERSION_SHA256='$NIFI_REGISTRY_DIGEST'|" Dockerfile
sed -i "s|<nifi.version>[^<]*</nifi.version>|<nifi.version>$NIFI_REGISTRY_VERSION</nifi.version>|" pom.xml
mkdir -p "$(dirname "$REPORT_FILE")"
printf 'F5 test upgrade to Apache NiFi Registry %s.\n' "$NIFI_REGISTRY_VERSION" >"$REPORT_FILE"

case "$F5_SCENARIO" in
    patch-secret) printf '\n%s\n' "$OPENAI_API_KEY" >>docs/installation-guide.md ;;
    artifact-secret) printf '\n%s\n' "$OPENAI_API_KEY" >>"$REPORT_FILE" ;;
esac
