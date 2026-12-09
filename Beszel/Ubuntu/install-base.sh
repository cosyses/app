#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Installs Beszel (lightweight server monitoring) from the binaries of the GitHub release: the hub (web UI and
history, PocketBase) or the agent (collects CPU, memory, disk, network, temperature and container stats).
With systemd it runs as the service beszel-hub or beszel-agent as the user beszel, otherwise (in a
container or a docker build) it gets start and stop scripts.

OPTIONS:
  --help      Show this message
  --type      What to install (hub or agent), default: hub
  --listen    Hub: address to serve the web UI on, default: 0.0.0.0:8090
              Agent: port, host:port or path of a unix socket the hub connects to, default: 45876
  --dataPath  Data directory, default: /var/lib/beszel (hub), /var/lib/beszel-agent (agent)
  --appUrl    Hub: public URL of the hub, used in links of notifications (optional)
  --key       Agent: public SSH key(s) of the hub, shown when adding a system in the hub
  --token     Agent: registration token of the hub for a WebSocket connection (optional, with --hubUrl)
  --hubUrl    Agent: URL of the hub for a WebSocket connection (optional, with --token)
  --docker    Agent: add the user beszel to the group docker for container stats (yes/no), default: yes
              if the group docker exists

Example: ${scriptFileName} --type hub --listen 0.0.0.0:8090 --appUrl https://monitor.example.com
         ${scriptFileName} --type agent --listen /var/lib/beszel-agent/socket/beszel.sock --key "ssh-ed25519 AAAA..."
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

# Set by the version specific install.sh which sources this script
if [[ -z "${beszelVersion}" ]]; then
  >&2 echo "No Beszel version specified!"
  echo ""
  exit 1
fi

type=
listen=
dataPath=
appUrl=
key=
token=
hubUrl=
docker=
source "${cosysesPath}/prepare-parameters.sh"

if [[ -z "${type}" ]]; then
  type="hub"
fi

if [[ "${type}" != "hub" ]] && [[ "${type}" != "agent" ]]; then
  >&2 echo "Invalid type: ${type}, use hub or agent"
  exit 1
fi

if [[ "${type}" == "hub" ]]; then
  beszelName="beszel"
  beszelServiceName="beszel-hub"
  if [[ -z "${listen}" ]]; then
    listen="0.0.0.0:8090"
  fi
  if [[ -z "${dataPath}" ]]; then
    dataPath="/var/lib/beszel"
  fi
else
  beszelName="beszel-agent"
  beszelServiceName="beszel-agent"
  if [[ -z "${listen}" ]]; then
    listen="45876"
  fi
  if [[ -z "${dataPath}" ]]; then
    dataPath="/var/lib/beszel-agent"
  fi
  if [[ -z "${key}" ]] && [[ -z "${token}" ]]; then
    >&2 echo "No key or token specified! The agent only accepts the hub with its key (or token)."
    usage
    exit 1
  fi
  if [[ -n "${token}" ]] && [[ -z "${hubUrl}" ]]; then
    >&2 echo "No hub URL specified for the token!"
    exit 1
  fi
  if [[ -z "${docker}" ]]; then
    if getent group docker >/dev/null; then
      docker="yes"
    else
      docker="no"
    fi
  fi
  if [[ "${docker}" != "yes" ]] && [[ "${docker}" != "no" ]]; then
    >&2 echo "Invalid value for docker: ${docker}, use yes or no"
    exit 1
  fi
fi

case "$(dpkg --print-architecture)" in
  amd64) beszelArchitecture="amd64";;
  arm64) beszelArchitecture="arm64";;
  *) >&2 echo "Unsupported architecture: $(dpkg --print-architecture)"; exit 1;;
esac

install-package ca-certificates
install-package wget

beszelArchive="${beszelName}_linux_${beszelArchitecture}.tar.gz"
beszelDownloadUrl="https://github.com/henrygd/beszel/releases/download/v${beszelVersion}"
beszelDownloadPath=$(mktemp -d)

echo "Downloading Beszel ${beszelVersion} from: ${beszelDownloadUrl}/${beszelArchive}"
wget -nv "${beszelDownloadUrl}/${beszelArchive}" -O "${beszelDownloadPath}/${beszelArchive}" 2>&1
wget -nv "${beszelDownloadUrl}/beszel_${beszelVersion}_checksums.txt" -O "${beszelDownloadPath}/checksums.txt" 2>&1

echo "Verifying checksum of: ${beszelArchive}"
(cd "${beszelDownloadPath}" && grep " ${beszelArchive}\$" checksums.txt | sha256sum --check --strict)

tar -xzf "${beszelDownloadPath}/${beszelArchive}" -C "${beszelDownloadPath}" "${beszelName}"
beszelBinary="/usr/local/bin/${beszelName}"
# A running binary can't be overwritten in place, install replaces it
install -m 0755 "${beszelDownloadPath}/${beszelName}" "${beszelBinary}"
rm -rf "${beszelDownloadPath}"
"${beszelBinary}" --version

if ! getent passwd beszel >/dev/null; then
  echo "Creating user: beszel"
  useradd --system --no-create-home --home-dir "${dataPath}" --shell /usr/sbin/nologin beszel
fi

mkdir -p /etc/beszel "${dataPath}"
chown beszel:beszel "${dataPath}"
chmod 0750 "${dataPath}"

beszelEnvironmentFile="/etc/beszel/${type}.env"
echo "Creating configuration at: ${beszelEnvironmentFile}"
if [[ "${type}" == "hub" ]]; then
  beszelCommand="${beszelBinary} serve --http ${listen} --dir ${dataPath}"
  echo "# Environment of the Beszel hub" >"${beszelEnvironmentFile}"
  if [[ -n "${appUrl}" ]]; then
    echo "APP_URL=\"${appUrl}\"" >>"${beszelEnvironmentFile}"
  fi
else
  beszelCommand="${beszelBinary}"
  cat <<EOF >"${beszelEnvironmentFile}"
# Environment of the Beszel agent
LISTEN="${listen}"
DATA_DIR="${dataPath}"
EOF
  # Unset instead of empty: an empty HUB_URL makes the agent try (and fail) a WebSocket connection
  if [[ -n "${key}" ]]; then
    echo "KEY=\"${key}\"" >>"${beszelEnvironmentFile}"
  fi
  if [[ -n "${token}" ]]; then
    echo "TOKEN=\"${token}\"" >>"${beszelEnvironmentFile}"
    echo "HUB_URL=\"${hubUrl}\"" >>"${beszelEnvironmentFile}"
  fi
fi
chown root:beszel "${beszelEnvironmentFile}"
chmod 0640 "${beszelEnvironmentFile}"

# Paths the service writes to: its data directory and, for an agent on a unix socket, the socket's directory
beszelWritablePaths="${dataPath}"
if [[ "${type}" == "agent" ]] && [[ "${listen}" == /* ]]; then
  beszelSocketPath=$(dirname "${listen}")
  echo "Creating socket directory at: ${beszelSocketPath}"
  mkdir -p "${beszelSocketPath}"
  chown beszel:beszel "${beszelSocketPath}"
  chmod 0750 "${beszelSocketPath}"
  if [[ "${beszelSocketPath}" != "${dataPath}" ]]; then
    beszelWritablePaths="${beszelWritablePaths} ${beszelSocketPath}"
  fi
fi

if [[ "${type}" == "agent" ]] && [[ "${docker}" == "yes" ]]; then
  echo "Adding user: beszel to group: docker"
  usermod -a -G docker beszel
fi

# systemd when it runs (a server), otherwise start and stop scripts (a container, also during a docker build,
# which has no /.dockerenv)
if [[ -d /run/systemd/system ]]; then
  echo "Creating systemd service at: /etc/systemd/system/${beszelServiceName}.service"
  cat <<EOF >"/etc/systemd/system/${beszelServiceName}.service"
[Unit]
Description=Beszel ${type}
Wants=network-online.target
After=network-online.target

[Service]
EnvironmentFile=${beszelEnvironmentFile}
ExecStart=${beszelCommand}
WorkingDirectory=${dataPath}
User=beszel
Restart=always
RestartSec=5

# Only the data directory (and the socket directory) are writable
ReadWritePaths=${beszelWritablePaths}
ProtectSystem=strict
ProtectHome=yes
PrivateTmp=yes
ProtectClock=yes
ProtectHostname=yes
ProtectKernelLogs=yes
ProtectKernelModules=yes
ProtectControlGroups=yes
NoNewPrivileges=yes
RestrictNamespaces=yes
RestrictRealtime=yes
RestrictSUIDSGID=yes
LockPersonality=yes
KeyringMode=private
RemoveIPC=yes
UMask=0077

[Install]
WantedBy=multi-user.target
EOF

  systemctl daemon-reload
  echo "Enabling ${beszelServiceName} service"
  systemctl enable "${beszelServiceName}.service"
  echo "Starting ${beszelServiceName} service"
  systemctl restart "${beszelServiceName}.service"
  sleep 2
  systemctl --no-pager status "${beszelServiceName}.service"
else
  mkdir -p /var/log/beszel

  echo "Creating start script at: /usr/local/bin/${beszelServiceName}.sh"
  cat <<EOF >"/usr/local/bin/${beszelServiceName}.sh"
#!/usr/bin/env bash
trap stop SIGTERM SIGINT SIGQUIT SIGHUP ERR
stop() {
  echo "Stopping Beszel ${type}"
  cat /var/run/${beszelServiceName}.pid | xargs kill -15
  exit
}
for command in "\$@"; do
  echo "Run: \${command}"
  /bin/bash "\${command}"
done
echo "Starting Beszel ${type}"
set -a
source ${beszelEnvironmentFile}
set +a
cd ${dataPath}
${beszelCommand} >>/var/log/beszel/${type}.log 2>&1 &
echo "\$!" > /var/run/${beszelServiceName}.pid
tail -f /dev/null & wait \$!
EOF
  chmod +x "/usr/local/bin/${beszelServiceName}.sh"

  if [[ -d /usr/local/lib/start/ ]]; then
    echo "Creating start script at: /usr/local/lib/start/10-${beszelServiceName}.sh"
    cat <<EOF >"/usr/local/lib/start/10-${beszelServiceName}.sh"
#!/usr/bin/env bash
echo "Starting Beszel ${type}"
set -a
source ${beszelEnvironmentFile}
set +a
cd ${dataPath}
nohup ${beszelCommand} >>/var/log/beszel/${type}.log 2>&1 &
echo "\$!" > /var/run/${beszelServiceName}.pid
EOF
    chmod +x "/usr/local/lib/start/10-${beszelServiceName}.sh"
  fi

  if [[ -d /usr/local/lib/stop/ ]]; then
    echo "Creating stop script at: /usr/local/lib/stop/10-${beszelServiceName}.sh"
    cat <<EOF >"/usr/local/lib/stop/10-${beszelServiceName}.sh"
#!/usr/bin/env bash
echo "Stopping Beszel ${type}"
if [[ -f /var/run/${beszelServiceName}.pid ]]; then
  kill -15 "\$(cat /var/run/${beszelServiceName}.pid)" 2>/dev/null || true
  rm -f /var/run/${beszelServiceName}.pid
fi
EOF
    chmod +x "/usr/local/lib/stop/10-${beszelServiceName}.sh"
  fi
fi
