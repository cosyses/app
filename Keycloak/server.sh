#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Sets up Keycloak (installed with: cosyses Keycloak) as a development server: HTTP, the built-in file database or a
PostgreSQL database, no hostname check (kc.sh start-dev). Not for production. Writes the start script
/usr/local/bin/keycloak-start and, in containers of the cosyses images, the start and stop scripts in
/usr/local/lib/start and /usr/local/lib/stop.

A realm file is imported when the server starts; a realm that exists already is left alone.

OPTIONS:
  --help              Show this message
  --port              HTTP port, default: 8080
  --bindAddress       Address to listen on, default: 127.0.0.1 or 0.0.0.0 if docker environment
  --adminUser         Name of the first administrator, default: admin
  --adminPassword     Password of the first administrator
  --realmFile         Path of a realm export (JSON) to import on start, default: none
  --databaseHost      Host name of a PostgreSQL server, default: none (the built-in file database)
  --databasePort      Port of the PostgreSQL server, default: 5432
  --databaseName      Name of the database, default: keycloak
  --databaseUser      User of the database, default: keycloak
  --databasePassword  Password of the database user, required with --databaseHost

Example: ${scriptFileName} --adminPassword secret --realmFile /var/www/app/keycloak/realm.json
Example: ${scriptFileName} --adminPassword secret --databaseHost database --databasePassword secret
EOF
}

port=
bindAddress=
adminUser=
adminPassword=
realmFile=
databaseHost=
databasePort=
databaseName=
databaseUser=
databasePassword=

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

source "${cosysesPath}/prepare-parameters.sh"

if [[ -z "${port}" ]]; then
  port="8080"
fi

# Development mode listens only on localhost by default, other containers and a proxy could not reach it
if [[ -z "${bindAddress}" ]]; then
  if [[ -f /.dockerenv ]]; then
    bindAddress="0.0.0.0"
  else
    bindAddress="127.0.0.1"
  fi
fi

if [[ -z "${adminUser}" ]]; then
  adminUser="admin"
fi

if [[ -z "${adminPassword}" ]]; then
  >&2 echo "No administrator password specified!"
  usage
  exit 1
fi

if [[ ! -x /opt/keycloak/current/bin/kc.sh ]]; then
  >&2 echo "Keycloak not found, install it first with: cosyses Keycloak"
  exit 1
fi

if [[ -n "${realmFile}" ]] && [[ ! -f "${realmFile}" ]]; then
  >&2 echo "Realm file not found: ${realmFile}"
  exit 1
fi

databaseSettings=
if [[ -n "${databaseHost}" ]]; then
  if [[ -z "${databasePassword}" ]]; then
    >&2 echo "No database password specified!"
    usage
    exit 1
  fi
  databaseSettings="export KC_DB=postgres
export KC_DB_URL=$(printf '%q' "jdbc:postgresql://${databaseHost}:${databasePort:-5432}/${databaseName:-keycloak}")
export KC_DB_USERNAME=$(printf '%q' "${databaseUser:-keycloak}")
export KC_DB_PASSWORD=$(printf '%q' "${databasePassword}")"
fi

echo "Creating start script at: /usr/local/bin/keycloak-start"
cat <<EOF > /usr/local/bin/keycloak-start
#!/usr/bin/env bash
# Written by: cosyses Keycloak server.sh
${databaseSettings}
export KC_BOOTSTRAP_ADMIN_USERNAME=$(printf '%q' "${adminUser}")
export KC_BOOTSTRAP_ADMIN_PASSWORD=$(printf '%q' "${adminPassword}")
realmFile=$(printf '%q' "${realmFile}")
# Both named: install gives only the directories it is told to their owner, not the parents it creates
install -d -o keycloak -g keycloak /opt/keycloak/current/data /opt/keycloak/current/data/import
if [[ -n "\${realmFile}" ]]; then
  install -m 0640 -o keycloak -g keycloak "\${realmFile}" /opt/keycloak/current/data/import/
fi
# The server keeps files relative to its working directory, so it has to be writable for its user
cd /opt/keycloak/current/data
exec setpriv --reuid keycloak --regid keycloak --init-groups env HOME=/opt/keycloak \\
  /opt/keycloak/current/bin/kc.sh start-dev --http-host $(printf '%q' "${bindAddress}") --http-port $(printf '%q' "${port}") --proxy-headers xforwarded --import-realm "\$@"
EOF
chmod 0700 /usr/local/bin/keycloak-start

if [[ -d /usr/local/lib/start/ ]]; then
  echo "Creating start script at: /usr/local/lib/start/50-keycloak.sh"
  cat <<EOF > /usr/local/lib/start/50-keycloak.sh
#!/usr/bin/env bash
echo "Starting Keycloak"
touch /usr/local/lib/start/container.out
nohup /usr/local/bin/keycloak-start >> /usr/local/lib/start/container.out 2>&1 &
echo "\$!" > /var/run/keycloak.pid
EOF
  chmod +x /usr/local/lib/start/50-keycloak.sh
fi

if [[ -d /usr/local/lib/stop/ ]]; then
  echo "Creating stop script at: /usr/local/lib/stop/50-keycloak.sh"
  cat <<EOF > /usr/local/lib/stop/50-keycloak.sh
#!/usr/bin/env bash
echo "Stopping Keycloak"
if [[ -f /var/run/keycloak.pid ]]; then
  pid=\$(cat /var/run/keycloak.pid)
  kill -15 "\${pid}" 2>/dev/null || true
  while kill -0 "\${pid}" 2>/dev/null; do sleep 1; done
  rm -f /var/run/keycloak.pid
fi
EOF
  chmod +x /usr/local/lib/stop/50-keycloak.sh
fi

if [[ ! -d /usr/local/lib/start/ ]]; then
  echo "Start the server with: keycloak-start"
fi
