#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

OPTIONS:
  --help         Show this message
  --port         Server port, default: 5432
  --bindAddress  Bind address, default: 127.0.0.1 or 0.0.0.0 if docker environment

Example: ${scriptFileName} --port 5432
EOF
}

if [[ -z "${applicationName}" ]]; then
  >&2 echo "No application name exported!"
  echo ""
  exit 1
fi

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

port=
bindAddress=
source "${cosysesPath}/prepare-parameters.sh"

if [[ -z "${port}" ]]; then
  port="5432"
fi

if [[ -z "${bindAddress}" ]]; then
  if [[ -f /.dockerenv ]]; then
    bindAddress="0.0.0.0"
  else
    bindAddress="127.0.0.1"
  fi
fi

# Set by the version specific install.sh which sources this script
if [[ -z "${postgresqlVersion}" ]]; then
  >&2 echo "No PostgreSQL version specified!"
  echo ""
  exit 1
fi

export DEBIAN_FRONTEND=noninteractive

# Set by the version specific install.sh: releases without packages of the version get them from the PostgreSQL project
# shellcheck disable=SC2154
if [[ "${postgresqlRepository}" == "pgdg" ]]; then
  install-package ca-certificates
  add-asc-repository pgdg.list https://apt.postgresql.org/pub/repos/apt "$(lsb_release -cs)-pgdg" main https://www.postgresql.org/media/keys/ACCC4CF8.asc
fi

configurationPath="/etc/postgresql/${postgresqlVersion}/main"
dataPath="/var/lib/postgresql/${postgresqlVersion}/main"
binPath="/usr/lib/postgresql/${postgresqlVersion}/bin"

# A new container with a data volume at /var/lib/postgresql finds the data of an earlier one without its configuration,
# which lives in /etc: the package then fails to set the cluster up. The data is moved aside, a new cluster is created
# for its configuration and the data is put back in its place.
keptDataPath=
if [[ -f "${dataPath}/PG_VERSION" ]] && [[ ! -f "${configurationPath}/postgresql.conf" ]]; then
  keptDataPath="${dataPath}.kept"
  if [[ -e "${keptDataPath}" ]]; then
    >&2 echo "Found data of an earlier installation at: ${keptDataPath}, move it back to ${dataPath} or remove it"
    exit 1
  fi
  if [[ "$(cat "${dataPath}/PG_VERSION")" != "${postgresqlVersion}" ]]; then
    >&2 echo "Data at ${dataPath} is of PostgreSQL $(cat "${dataPath}/PG_VERSION"), not ${postgresqlVersion}"
    exit 1
  fi
  echo "Keeping existing data at: ${dataPath}"
  mv "${dataPath}" "${keptDataPath}"
fi

echo "Installing PostgreSQL ${postgresqlVersion}"
install-package "postgresql-${postgresqlVersion}"
install-package "postgresql-client-${postgresqlVersion}"

if [[ ! -f "${configurationPath}/postgresql.conf" ]]; then
  echo "Creating cluster"
  pg_createcluster "${postgresqlVersion}" main
fi

echo "Setting port to: ${port}"
replace-file-content "${configurationPath}/postgresql.conf" "port = ${port}" "port = 5432" 0

echo "Allowing binding from: ${bindAddress}"
add-file-content-after "${configurationPath}/postgresql.conf" "listen_addresses = '${bindAddress}'" "#listen_addresses = 'localhost'" 1

if [[ "${bindAddress}" != "127.0.0.1" ]] && [[ "${bindAddress}" != "localhost" ]]; then
  echo "Allowing password logins from other hosts"
  # Appended directly: the file helpers' patterns exceed PCRE's limits on pg_hba.conf's aligned lines
  for network in 0.0.0.0/0 ::/0; do
    if ! grep -qE "^host[[:space:]]+all[[:space:]]+all[[:space:]]+${network//./\\.}[[:space:]]" "${configurationPath}/pg_hba.conf"; then
      echo "host    all             all             ${network}    scram-sha-256" >> "${configurationPath}/pg_hba.conf"
    fi
  done
fi

if [[ -f /.dockerenv ]]; then
  # pg_ctlcluster starts the server directly without systemd; it would hand over to systemctl if systemd ran
  echo "Creating start script at: /usr/local/bin/postgresql.sh"
  cat <<EOF > /usr/local/bin/postgresql.sh
#!/usr/bin/env bash
trap stop SIGTERM SIGINT SIGQUIT SIGHUP ERR
stop() {
  echo "Stopping PostgreSQL"
  pg_ctlcluster ${postgresqlVersion} main stop
  exit
}
for command in "\$@"; do
  echo "Run: \${command}"
  /bin/bash "\${command}"
done
/usr/bin/install -m 2775 -o postgres -g postgres -d /var/run/postgresql
echo "Starting PostgreSQL"
pg_ctlcluster ${postgresqlVersion} main status > /dev/null || pg_ctlcluster ${postgresqlVersion} main start
tail -f /var/log/postgresql/postgresql-${postgresqlVersion}-main.log & wait \$!
EOF
  chmod +x /usr/local/bin/postgresql.sh

  if [[ -d /usr/local/lib/start/ ]]; then
    echo "Creating start script at: /usr/local/lib/start/10-postgresql.sh"
    cat <<EOF > /usr/local/lib/start/10-postgresql.sh
#!/usr/bin/env bash
/usr/bin/install -m 2775 -o postgres -g postgres -d /var/run/postgresql
# A data volume mounted at /var/lib/postgresql must belong to the server's user
chown -R postgres:postgres /var/lib/postgresql
echo "Starting PostgreSQL"
pg_ctlcluster ${postgresqlVersion} main status > /dev/null || pg_ctlcluster ${postgresqlVersion} main start
EOF
    chmod +x /usr/local/lib/start/10-postgresql.sh
  fi

  if [[ -d /usr/local/lib/stop/ ]]; then
    echo "Creating stop script at: /usr/local/lib/stop/10-postgresql.sh"
    cat <<EOF > /usr/local/lib/stop/10-postgresql.sh
#!/usr/bin/env bash
echo "Stopping PostgreSQL"
pg_ctlcluster ${postgresqlVersion} main stop
EOF
    chmod +x /usr/local/lib/stop/10-postgresql.sh
  fi
fi

if [[ -n "${keptDataPath}" ]]; then
  echo "Using existing data from: ${keptDataPath}"
  if pg_ctlcluster "${postgresqlVersion}" main status > /dev/null; then
    pg_ctlcluster "${postgresqlVersion}" main stop
  fi
  rm -rf "${dataPath}"
  mv "${keptDataPath}" "${dataPath}"
  chown -R postgres:postgres "${dataPath}"
fi

echo "Starting PostgreSQL"
/usr/bin/install -m 2775 -o postgres -g postgres -d /var/run/postgresql
pg_ctlcluster "${postgresqlVersion}" main status > /dev/null || pg_ctlcluster "${postgresqlVersion}" main start

echo "PostgreSQL ${postgresqlVersion} installed: ${binPath}, data in ${dataPath}"
