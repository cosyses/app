#!/bin/bash -e

# Sets userHome to a home directory the user can write to: npm, NuGet, Cargo, Go, Hex and other package managers keep
# their downloads there. Users without one (www-data has a home that belongs to root or does not exist) get a directory
# below userHomeBase. To be sourced. Set by the caller: user, optional userHomeBase (default: /var/lib/cosyses-home).

if [[ -z "${user}" ]]; then
  >&2 echo "No user set!"
  exit 1
fi

userHome=$(getent passwd "${user}" | cut -d: -f6)
if [[ -z "${userHome}" ]] || [[ ! -d "${userHome}" ]] || [[ $(stat -c '%U' "${userHome}") != "${user}" ]]; then
  userHome="${userHomeBase:-/var/lib/cosyses-home}/${user}"
  echo "Using home: ${userHome}"
  mkdir -p "${userHome}"
  chown "${user}": "${userHome}"
fi
