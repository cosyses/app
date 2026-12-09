#!/bin/bash -e

# Set by the version specific install.sh which sources this script
if [[ -z "${phpVersion}" ]]; then
  >&2 echo "No PHP version set!"
  echo ""
  exit 1
fi

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

OPTIONS:
  --help   Show this message
  --clean  Flag if apache packages should be cleaned, default: yes

Example: ${scriptFileName}
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  usage
  exit 1
fi

clean=
source "${cosysesPath}/prepare-parameters.sh"

if [[ -z "${clean}" ]]; then
  clean="yes"
fi

if [[ "${distribution}" == "Debian" ]] || [[ "${release}" == "26.04" ]]; then
  # The packages of Ondřej Surý for Debian, and for Ubuntu releases his PPA does not build for
  osCodename=$(awk -F= '/^VERSION_CODENAME=/{print $2}' /etc/os-release | tr -d '"')
  add-gpg-repository "php.list" "https://packages.sury.org/php/" "${osCodename}" "main" "https://packages.sury.org/php/apt.gpg"
else
  install-package python3-software-properties
  add-ppa-repository ppa:ondrej/php
fi
install-package "php${phpVersion}"
update-alternatives --set php "/usr/bin/php${phpVersion}"
update-alternatives --set phar "/usr/bin/phar${phpVersion}"
update-alternatives --set phar.phar "/usr/bin/phar.phar${phpVersion}"
if [[ "${clean}" == "yes" ]]; then
  echo "Cleaning Apache packages"
  purge-package apache2
  clean-packages
fi
install-package php-pear 1:1.10

mkdir -p /var/log/php
chown root:www-data /var/log/php
chmod 0660 /var/log/php

replace-file-content /etc/php/${phpVersion}/cli/php.ini "max_execution_time = 14400" "max_execution_time = 30"
replace-file-content /etc/php/${phpVersion}/cli/php.ini "max_input_time = 14400" "max_input_time = 60"
replace-file-content /etc/php/${phpVersion}/cli/php.ini "memory_limit = 4096M" "memory_limit = -1"
add-file-content-after /etc/php/${phpVersion}/cli/php.ini "error_log = /var/log/php/cli.log" "error_log = syslog" 1

update-alternatives --set php "$(which php${phpVersion})"

mkdir -p /var/www
chown www-data: /var/www

if [[ ! -d /run/systemd/system ]]; then
  echo "Creating start script at: /usr/local/bin/php.sh"
  cat <<EOF > /usr/local/bin/php.sh
#!/usr/bin/env bash
trap stop SIGTERM SIGINT SIGQUIT SIGHUP ERR
stop() {
  echo "Stopping PHP CLI"
  exit
}
for command in "\$@"; do
  echo "Run: \${command}"
  /bin/bash "\${command}"
done
echo "Starting PHP CLI"
tail -f /dev/null & wait \$!
EOF
  chmod +x /usr/local/bin/php.sh
fi
