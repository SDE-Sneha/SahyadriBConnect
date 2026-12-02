#!/usr/bin/env bash
set -euo pipefail

backend_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
env_file="$backend_dir/../.env"
if [[ ! -r "$env_file" ]]; then
    printf 'Create the repository root .env from .env.example before starting the backend.\n' >&2
    exit 1
fi

set -a
source "$env_file"
set +a
export POSTGRES_PORT="${POSTGRES_PORT:-5432}"

cd "$backend_dir"
exec ./mvnw spring-boot:run -Dspring-boot.run.profiles=local \
    -Dspring-boot.run.jvmArguments=-Dspring.devtools.restart.enabled=false
