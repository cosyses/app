#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Installs cloudflared (connector of a Cloudflare Tunnel) from the binary of the GitHub release and runs the tunnel of
the token. The tunnel's routes (public hostnames) are configured at Cloudflare. With systemd it runs as the service
cloudflared as the user cloudflared, otherwise (in a container or a docker build) it gets start and stop scripts,
which also take the token from the environment variable TUNNEL_TOKEN.

OPTIONS:
  --help     Show this message
  --token    Token of the tunnel (from the Cloudflare dashboard), optional in a container
  --metrics  Address of the metrics server, which also answers /ready, default: 127.0.0.1:20241

Example: ${scriptFileName} --token eyJhIjoi...
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

# Set by the version specific install.sh which sources this script
if [[ -z "${cloudflaredVersion}" ]] || [[ -z "${cloudflaredChecksumAmd64}" ]] || [[ -z "${cloudflaredChecksumArm64}" ]]; then
  >&2 echo "No cloudflared version and checksums specified!"
  echo ""
  exit 1
fi

token=
metrics=
source "${cosysesPath}/prepare-parameters.sh"

if [[ -z "${metrics}" ]]; then
  metrics="127.0.0.1:20241"
fi

if [[ -d /run/systemd/system ]] && [[ -z "${token}" ]]; then
  >&2 echo "No token specified!"
  usage
  exit 1
fi

case "$(dpkg --print-architecture)" in
  amd64) cloudflaredArchitecture="amd64"; cloudflaredChecksum="${cloudflaredChecksumAmd64}";;
  arm64) cloudflaredArchitecture="arm64"; cloudflaredChecksum="${cloudflaredChecksumArm64}";;
  *) >&2 echo "Unsupported architecture: $(dpkg --print-architecture)"; exit 1;;
esac

install-package ca-certificates
install-package wget

cloudflaredBinaryName="cloudflared-linux-${cloudflaredArchitecture}"
cloudflaredDownloadUrl="https://github.com/cloudflare/cloudflared/releases/download/${cloudflaredVersion}/${cloudflaredBinaryName}"
cloudflaredDownloadPath=$(mktemp -d)

echo "Downloading cloudflared ${cloudflaredVersion} from: ${cloudflaredDownloadUrl}"
wget -nv "${cloudflaredDownloadUrl}" -O "${cloudflaredDownloadPath}/${cloudflaredBinaryName}" 2>&1

echo "Verifying checksum of: ${cloudflaredBinaryName}"
echo "${cloudflaredChecksum}  ${cloudflaredDownloadPath}/${cloudflaredBinaryName}" | sha256sum --check --strict

install -m 0755 "${cloudflaredDownloadPath}/${cloudflaredBinaryName}" /usr/local/bin/cloudflared
rm -rf "${cloudflaredDownloadPath}"
cloudflared --version

if ! getent passwd cloudflared >/dev/null; then
  echo "Creating user: cloudflared"
  useradd --system --no-create-home --home-dir /nonexistent --shell /usr/sbin/nologin cloudflared
fi

mkdir -p /etc/cloudflared
cloudflaredEnvironmentFile="/etc/cloudflared/tunnel.env"
echo "Creating configuration at: ${cloudflaredEnvironmentFile}"
echo "# Environment of cloudflared" > "${cloudflaredEnvironmentFile}"
if [[ -n "${token}" ]]; then
  echo "TUNNEL_TOKEN=\"${token}\"" >> "${cloudflaredEnvironmentFile}"
fi
chown root:cloudflared "${cloudflaredEnvironmentFile}"
chmod 0640 "${cloudflaredEnvironmentFile}"

# Updates come through this routine, not through cloudflared itself
cloudflaredCommand="/usr/local/bin/cloudflared --no-autoupdate tunnel --metrics ${metrics} run"

# systemd when it runs (a server), otherwise start and stop scripts (a container, also during a docker build,
# which has no /.dockerenv)
if [[ -d /run/systemd/system ]]; then
  echo "Creating systemd service at: /etc/systemd/system/cloudflared.service"
  cat <<EOF >/etc/systemd/system/cloudflared.service
[Unit]
Description=cloudflared (Cloudflare Tunnel)
Wants=network-online.target
After=network-online.target

[Service]
EnvironmentFile=${cloudflaredEnvironmentFile}
ExecStart=${cloudflaredCommand}
User=cloudflared
Restart=always
RestartSec=5

ProtectSystem=strict
ProtectHome=yes
PrivateTmp=yes
ProtectClock=yes
ProtectHostname=yes
ProtectKernelLogs=yes
ProtectKernelModules=yes
ProtectKernelTunables=yes
ProtectControlGroups=yes
NoNewPrivileges=yes
RestrictNamespaces=yes
RestrictRealtime=yes
RestrictSUIDSGID=yes
LockPersonality=yes

[Install]
WantedBy=multi-user.target
EOF

  systemctl daemon-reload
  echo "Enabling cloudflared service"
  systemctl enable cloudflared.service
  echo "Starting cloudflared service"
  systemctl restart cloudflared.service
  sleep 2
  systemctl --no-pager status cloudflared.service
else
  mkdir -p /var/log/cloudflared

  # The token from the environment of the container wins over an empty one in the file
  cloudflaredStart="if [[ -z \"\${TUNNEL_TOKEN}\" ]]; then set -a; source ${cloudflaredEnvironmentFile}; set +a; fi"

  echo "Creating start script at: /usr/local/bin/cloudflared.sh"
  cat <<EOF > /usr/local/bin/cloudflared.sh
#!/usr/bin/env bash
trap stop SIGTERM SIGINT SIGQUIT SIGHUP ERR
stop() {
  echo "Stopping cloudflared"
  cat /var/run/cloudflared.pid | xargs kill -15
  exit
}
for command in "\$@"; do
  echo "Run: \${command}"
  /bin/bash "\${command}"
done
echo "Starting cloudflared"
${cloudflaredStart}
${cloudflaredCommand} >>/var/log/cloudflared/cloudflared.log 2>&1 &
echo "\$!" > /var/run/cloudflared.pid
tail -f /dev/null & wait \$!
EOF
  chmod +x /usr/local/bin/cloudflared.sh

  if [[ -d /usr/local/lib/start/ ]]; then
    echo "Creating start script at: /usr/local/lib/start/10-cloudflared.sh"
    cat <<EOF > /usr/local/lib/start/10-cloudflared.sh
#!/usr/bin/env bash
echo "Starting cloudflared"
${cloudflaredStart}
nohup ${cloudflaredCommand} >>/var/log/cloudflared/cloudflared.log 2>&1 &
echo "\$!" > /var/run/cloudflared.pid
EOF
    chmod +x /usr/local/lib/start/10-cloudflared.sh
  fi

  if [[ -d /usr/local/lib/stop/ ]]; then
    echo "Creating stop script at: /usr/local/lib/stop/10-cloudflared.sh"
    cat <<EOF > /usr/local/lib/stop/10-cloudflared.sh
#!/usr/bin/env bash
echo "Stopping cloudflared"
if [[ -f /var/run/cloudflared.pid ]]; then
  kill -15 "\$(cat /var/run/cloudflared.pid)" 2>/dev/null || true
  rm -f /var/run/cloudflared.pid
fi
EOF
    chmod +x /usr/local/lib/stop/10-cloudflared.sh
  fi
fi
