#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Installs the OpenLDAP 2.6 server (slapd) and its client tools from the Ubuntu packages, with one directory for the
domain and the administrator cn=admin,<base DN>. A server that is installed already keeps its directory.
Entries are added with: cosyses OpenLDAP 2.6 import.sh

OPTIONS:
  --help           Show this message
  --domain         Domain the base DN is made of (example.com: dc=example,dc=com), default: example.com
  --organization   Name of the organization, default: the domain
  --adminPassword  Password of the administrator
  --port           Port, default: 389
  --bindAddress    Bind address, default: 127.0.0.1 or 0.0.0.0 if docker environment

Example: ${scriptFileName} --domain example.com --organization Example --adminPassword secret
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

domain=
organization=
adminPassword=
port=
bindAddress=
source "${cosysesPath}/prepare-parameters.sh"

if [[ -z "${domain}" ]]; then
  domain="example.com"
fi

if [[ -z "${organization}" ]]; then
  organization="${domain}"
fi

if [[ -z "${adminPassword}" ]]; then
  >&2 echo "No administrator password specified!"
  usage
  exit 1
fi

if [[ -z "${port}" ]]; then
  port="389"
fi

if [[ -z "${bindAddress}" ]]; then
  if [[ -f /.dockerenv ]]; then
    bindAddress="0.0.0.0"
  else
    bindAddress="127.0.0.1"
  fi
fi

export DEBIAN_FRONTEND=noninteractive

if [[ -x /usr/sbin/slapd ]]; then
  echo "OpenLDAP already installed, keeping its directory"
else
  # The package creates the directory from these answers when it is installed
  install-package debconf-utils
  debconf-set-selections <<EOF
slapd slapd/no_configuration boolean false
slapd slapd/domain string ${domain}
slapd shared/organization string ${organization}
slapd slapd/password1 password ${adminPassword}
slapd slapd/password2 password ${adminPassword}
slapd slapd/purge_database boolean false
slapd slapd/move_old_database boolean true
EOF
fi

install-package slapd 2.6
install-package ldap-utils 2.6

serverUrls="ldap://${bindAddress}:${port}/ ldapi:///"

if [[ -d /run/systemd/system ]]; then
  echo "Listening on: ${serverUrls}"
  sed -i "s|^SLAPD_SERVICES=.*|SLAPD_SERVICES=\"${serverUrls}\"|" /etc/default/slapd
  service slapd restart
else
  # The package may have started the server with its own addresses
  if pgrep -x slapd > /dev/null; then
    pkill -x slapd
    while pgrep -x slapd > /dev/null; do sleep 1; done
  fi

  echo "Creating start script at: /usr/local/bin/openldap-start"
  cat <<EOF > /usr/local/bin/openldap-start
#!/usr/bin/env bash
# Written by: cosyses OpenLDAP
# slapd reserves memory for every file it may open, and containers often allow a billion
ulimit -n 1024
/usr/bin/install -d -o openldap -g openldap /var/run/slapd
exec /usr/sbin/slapd -h "${serverUrls}" -g openldap -u openldap -F /etc/ldap/slapd.d
EOF
  chmod +x /usr/local/bin/openldap-start

  if [[ -d /usr/local/lib/start/ ]]; then
    echo "Creating start script at: /usr/local/lib/start/10-openldap.sh"
    cat <<EOF > /usr/local/lib/start/10-openldap.sh
#!/usr/bin/env bash
echo "Starting OpenLDAP"
pgrep -x slapd > /dev/null || /usr/local/bin/openldap-start
EOF
    chmod +x /usr/local/lib/start/10-openldap.sh
  fi

  if [[ -d /usr/local/lib/stop/ ]]; then
    echo "Creating stop script at: /usr/local/lib/stop/10-openldap.sh"
    cat <<EOF > /usr/local/lib/stop/10-openldap.sh
#!/usr/bin/env bash
echo "Stopping OpenLDAP"
pkill -x slapd || true
while pgrep -x slapd > /dev/null; do sleep 1; done
EOF
    chmod +x /usr/local/lib/stop/10-openldap.sh
  fi

  echo "Starting OpenLDAP"
  /usr/local/bin/openldap-start
fi
