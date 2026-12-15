#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Installs the extension pgvector (vector similarity search) for the PostgreSQL version given to cosyses. A database
gets it with CREATE EXTENSION vector, e.g. through create-user.sh --extensions vector.

OPTIONS:
  --help  Show this message

Example: cosyses PostgreSQL 18 pgvector.sh
EOF
}

if [[ -z "${applicationVersion}" ]]; then
  >&2 echo "No application version exported!"
  echo ""
  exit 1
fi

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

source "${cosysesPath}/prepare-parameters.sh"

export DEBIAN_FRONTEND=noninteractive

echo "Installing pgvector for PostgreSQL ${applicationVersion}"
install-package "postgresql-${applicationVersion}-pgvector"
