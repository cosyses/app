#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Installs Microsoft SQL Server from the package repository of Microsoft, accepts its license, sets the password of the
administrator sa and installs the command line tools (sqlcmd, bcp) of mssql-tools18 to /usr/local/bin. In containers of
the cosyses images the server starts with the container (start and stop scripts, no systemd), otherwise as the systemd
service mssql-server. Data, logs and the configuration are in /var/opt/mssql. The server needs at least 2 GB of memory.

OPTIONS:
  --help         Show this message
  --saPassword   Password of the administrator sa, at least 8 characters of three of these kinds: upper case,
                 lower case, digits, symbols
  --edition      Edition (Evaluation, Developer, Express, Web, Standard, Enterprise or a product key), default: Developer
  --port         Server port, default: 1433
  --memoryLimit  Memory the server may use in MB, default: 2048

Example: ${scriptFileName} --saPassword Secret.Pass1
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

# Set by the version specific install.sh which sources this script
if [[ -z "${sqlserverVersion}" ]]; then
  >&2 echo "No SQL Server version specified!"
  echo ""
  exit 1
fi

saPassword=
edition=
port=
memoryLimit=
source "${cosysesPath}/prepare-parameters.sh"

if [[ -z "${saPassword}" ]]; then
  >&2 echo "No sa password specified!"
  usage
  exit 1
fi

if [[ -z "${edition}" ]]; then
  edition="Developer"
fi

if [[ -z "${port}" ]]; then
  port="1433"
fi

if [[ -z "${memoryLimit}" ]]; then
  memoryLimit="2048"
fi

export DEBIAN_FRONTEND=noninteractive
export ACCEPT_EULA=Y

release=$(lsb_release -rs)
codename=$(lsb_release -cs)

add-asc-repository "mssql-server-${sqlserverVersion}.list" "https://packages.microsoft.com/ubuntu/${release}/mssql-server-${sqlserverVersion}" "${codename}" main https://packages.microsoft.com/keys/microsoft.asc
add-asc-repository microsoft-prod.list "https://packages.microsoft.com/ubuntu/${release}/prod" "${codename}" main https://packages.microsoft.com/keys/microsoft.asc

echo "msodbcsql18 msodbcsql/ACCEPT_EULA boolean true" | debconf-set-selections
echo "mssql-tools18 mssql-tools/ACCEPT_EULA boolean true" | debconf-set-selections

install-package mssql-server
install-package mssql-tools18
install-package unixodbc

ln -sf /opt/mssql-tools18/bin/sqlcmd /usr/local/bin/sqlcmd
ln -sf /opt/mssql-tools18/bin/bcp /usr/local/bin/bcp

echo "Setting port to: ${port}"
/opt/mssql/bin/mssql-conf set network.tcpport "${port}"
echo "Setting memory limit to: ${memoryLimit} MB"
/opt/mssql/bin/mssql-conf set memory.memorylimitmb "${memoryLimit}"

mkdir -p /var/opt/mssql
chown -R mssql:mssql /var/opt/mssql

waitForServer()
{
  echo "Waiting for SQL Server"
  for _ in {1..90}; do
    if /opt/mssql-tools18/bin/sqlcmd -C -S "127.0.0.1,${port}" -U sa -P "${saPassword}" -Q "SET NOCOUNT ON; SELECT 1" -b -l 2 >/dev/null 2>&1; then
      echo "SQL Server is ready"
      return 0
    fi
    sleep 2
  done
  >&2 echo "SQL Server did not start in time"
  if [[ -f /var/opt/mssql/log/errorlog ]]; then
    >&2 tail -n 30 /var/opt/mssql/log/errorlog
  fi
  return 1
}

if [[ -f /.dockerenv ]]; then
  # Without systemd the server runs directly, on its first start it creates the system databases with the sa password
  # of the environment (later starts ignore it); a data volume mounted at /var/opt/mssql keeps them
  cat <<EOF > /usr/local/bin/mssql-start.sh
#!/usr/bin/env bash
chown -R mssql:mssql /var/opt/mssql
if pgrep -u mssql -f /opt/mssql/bin/sqlservr >/dev/null; then
  echo "SQL Server already running"
  exit 0
fi
echo "Starting SQL Server"
touch /var/log/mssql.log
setsid nohup runuser -u mssql -- env ACCEPT_EULA=Y MSSQL_PID=$(printf '%q' "${edition}") MSSQL_SA_PASSWORD=$(printf '%q' "${saPassword}") /opt/mssql/bin/sqlservr >> /var/log/mssql.log 2>&1 < /dev/null &
EOF
  chmod 0700 /usr/local/bin/mssql-start.sh

  cat <<EOF > /usr/local/bin/mssql-stop.sh
#!/usr/bin/env bash
echo "Stopping SQL Server"
pkill -15 -u mssql -f /opt/mssql/bin/sqlservr || true
for i in {1..60}; do
  pgrep -u mssql -f /opt/mssql/bin/sqlservr >/dev/null || exit 0
  sleep 1
done
pkill -9 -u mssql -f /opt/mssql/bin/sqlservr || true
EOF
  chmod 0755 /usr/local/bin/mssql-stop.sh

  # regular files, not links: the container start script only runs files (find -type f)
  if [[ -d /usr/local/lib/start/ ]]; then
    echo "Creating start script at: /usr/local/lib/start/10-mssql.sh"
    printf '#!/usr/bin/env bash\n/usr/local/bin/mssql-start.sh\n' > /usr/local/lib/start/10-mssql.sh
    chmod 0755 /usr/local/lib/start/10-mssql.sh
  fi

  if [[ -d /usr/local/lib/stop/ ]]; then
    echo "Creating stop script at: /usr/local/lib/stop/10-mssql.sh"
    printf '#!/usr/bin/env bash\n/usr/local/bin/mssql-stop.sh\n' > /usr/local/lib/stop/10-mssql.sh
    chmod 0755 /usr/local/lib/stop/10-mssql.sh
  fi

  /usr/local/bin/mssql-start.sh
else
  echo "Setting up SQL Server with edition: ${edition}"
  MSSQL_PID="${edition}" MSSQL_SA_PASSWORD="${saPassword}" /opt/mssql/bin/mssql-conf -n setup accept-eula
  systemctl enable mssql-server
  systemctl restart mssql-server
fi

waitForServer

/opt/mssql-tools18/bin/sqlcmd -C -S "127.0.0.1,${port}" -U sa -P "${saPassword}" -h -1 -Q "SET NOCOUNT ON; SELECT @@VERSION"
