#!/usr/bin/env bash
set -euo pipefail

project_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
repository="https://github.com/FuzzAnything/HarnessMinimizer.git"
ref="refs/heads/daily-test"
if ! revision="$(git ls-remote --exit-code --heads "$repository" "$ref" | cut -f1)"; then
    echo "Cannot resolve HarnessMinimizer daily-test. The image was not built." >&2
    exit 1
fi
if [[ ! "$revision" =~ ^[0-9a-f]{40}$ ]]; then
    echo "HarnessMinimizer daily-test did not resolve to one commit. The image was not built." >&2
    exit 1
fi

echo "Building fuzzagent with HarnessMinimizer daily-test at $revision"
exec docker buildx build --load -t fuzzagent -f "$project_dir/docker/Dockerfile" "$@" \
    --build-arg "HARNESSMINIMIZER_REF=$revision" "$project_dir"
