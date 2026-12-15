#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Installs the release binary of MailHog (a static Go binary, mail catcher for development: an SMTP server that keeps every
mail and shows it in a web interface) to /usr/local/bin/MailHog. In containers of the cosyses images MailHog starts with
the container (start and stop scripts), otherwise as the systemd service mailhog. Runs as the user nobody, mails are
kept in memory.

OPTIONS:
  --help         Show this message
  --smtpPort     SMTP port, default: 1025
  --httpPort     Port of the web interface and the API, default: 8025
  --bindAddress  Bind address, default: 127.0.0.1 or 0.0.0.0 if docker environment

Example: ${scriptFileName} --smtpPort 1025 --httpPort 8025
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

smtpPort=
httpPort=
bindAddress=
source "${cosysesPath}/prepare-parameters.sh"

if [[ -z "${smtpPort}" ]]; then
  smtpPort="1025"
fi

if [[ -z "${httpPort}" ]]; then
  httpPort="8025"
fi

if [[ -z "${bindAddress}" ]]; then
  if [[ -f /.dockerenv ]]; then
    bindAddress="0.0.0.0"
  else
    bindAddress="127.0.0.1"
  fi
fi

mailhogVersion="1.0.1"

# The project only released binaries for 32 and 64 bit x86 and 32 bit ARM
architecture=$(uname -m)
if [[ "${architecture}" == "x86_64" ]]; then
  platform="linux_amd64"
elif [[ "${architecture}" == "i686" ]] || [[ "${architecture}" == "i386" ]]; then
  platform="linux_386"
else
  >&2 echo "Unsupported architecture: ${architecture}"
  exit 1
fi

if [[ -x /usr/local/bin/MailHog ]]; then
  echo "MailHog already installed"
else
  downloadUrl="https://github.com/mailhog/MailHog/releases/download/v${mailhogVersion}/MailHog_${platform}"
  echo "Downloading MailHog ${mailhogVersion} from: ${downloadUrl}"
  wget -nv -O /usr/local/bin/MailHog "${downloadUrl}"
  chmod 0755 /usr/local/bin/MailHog
fi

startCommand="/usr/local/bin/MailHog -smtp-bind-addr ${bindAddress}:${smtpPort} -api-bind-addr ${bindAddress}:${httpPort} -ui-bind-addr ${bindAddress}:${httpPort}"

if [[ -f /.dockerenv ]]; then
  echo "Creating start script at: /usr/local/bin/mailhog-start.sh"
  cat <<EOF > /usr/local/bin/mailhog-start.sh
#!/usr/bin/env bash
if pgrep -x MailHog >/dev/null; then
  echo "MailHog already running"
  exit 0
fi
echo "Starting MailHog"
touch /var/log/mailhog.log
chown nobody /var/log/mailhog.log
setsid nohup runuser -u nobody -- ${startCommand} >> /var/log/mailhog.log 2>&1 < /dev/null &
EOF
  chmod 0755 /usr/local/bin/mailhog-start.sh

  echo "Creating stop script at: /usr/local/bin/mailhog-stop.sh"
  cat <<EOF > /usr/local/bin/mailhog-stop.sh
#!/usr/bin/env bash
echo "Stopping MailHog"
pkill -x MailHog || true
EOF
  chmod 0755 /usr/local/bin/mailhog-stop.sh

  # regular files, not links: the container start script only runs files (find -type f)
  if [[ -d /usr/local/lib/start/ ]]; then
    echo "Creating start script at: /usr/local/lib/start/10-mailhog.sh"
    printf '#!/usr/bin/env bash\n/usr/local/bin/mailhog-start.sh\n' > /usr/local/lib/start/10-mailhog.sh
    chmod 0755 /usr/local/lib/start/10-mailhog.sh
  fi
  if [[ -d /usr/local/lib/stop/ ]]; then
    echo "Creating stop script at: /usr/local/lib/stop/10-mailhog.sh"
    printf '#!/usr/bin/env bash\n/usr/local/bin/mailhog-stop.sh\n' > /usr/local/lib/stop/10-mailhog.sh
    chmod 0755 /usr/local/lib/stop/10-mailhog.sh
  fi

  /usr/local/bin/mailhog-stop.sh
  /usr/local/bin/mailhog-start.sh
else
  echo "Creating systemd service at: /etc/systemd/system/mailhog.service"
  cat <<EOF > /etc/systemd/system/mailhog.service
[Unit]
Description=MailHog
After=network.target

[Service]
Type=simple
User=nobody
ExecStart=${startCommand}
Restart=on-failure

[Install]
WantedBy=multi-user.target
EOF
  systemctl daemon-reload
  systemctl enable mailhog
  systemctl restart mailhog
fi

checkAddress="${bindAddress}"
if [[ "${checkAddress}" == "0.0.0.0" ]]; then
  checkAddress="127.0.0.1"
fi

echo "Waiting for MailHog"
mailhogRunning=0
for _ in {1..30}; do
  if wget -q -O /dev/null "http://${checkAddress}:${httpPort}/api/v2/messages"; then
    mailhogRunning=1
    break
  fi
  sleep 1
done
if [[ "${mailhogRunning}" == 0 ]]; then
  >&2 echo "MailHog did not start"
  exit 1
fi
echo "MailHog is listening, SMTP on port: ${smtpPort}, web interface on port: ${httpPort}"
