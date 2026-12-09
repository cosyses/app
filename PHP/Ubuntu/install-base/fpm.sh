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

Installs PHP FPM listening on an address and port. With systemd it runs as the service php<version>-fpm, otherwise
(in a container or a docker build) it gets start and stop scripts. With --foreground yes (without systemd only),
/usr/local/bin/php.sh runs FPM in the foreground as the command of a container, and FPM and PHP log to stderr.

OPTIONS:
  --help         Show this message
  --bindAddress  Host name or ip address, default: 127.0.0.1
  --port         Port of installation, default: 9000
  --foreground   Run FPM in the foreground with logs to stderr (yes/no), without systemd only, default: no

Example: ${scriptFileName} --port 9000
Example: ${scriptFileName} --bindAddress 0.0.0.0 --port 9000 --foreground yes
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  usage
  exit 1
fi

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

bindAddress=
port=
foreground=
source "${cosysesPath}/prepare-parameters.sh"

if [[ -z "${bindAddress}" ]]; then
  bindAddress="127.0.0.1"
fi

if [[ -z "${port}" ]]; then
  port="9000"
fi

if [[ "${foreground}" == 1 ]]; then
  foreground="yes"
fi

# The foreground is for the command of a container, with systemd FPM is a service
if [[ -z "${foreground}" ]] || [[ -d /run/systemd/system ]]; then
  foreground="no"
fi

if [[ -z "$(command -v "php${phpVersion}")" ]]; then
  cosyses \
    --applicationName "${applicationName}" \
    --applicationVersion "${applicationVersion}" \
    --type cli
fi

install-package "php${phpVersion}-fpm"

echo "Stopping service"
service "php${phpVersion}-fpm" stop

replace-file-content /etc/php/${phpVersion}/fpm/php-fpm.conf "error_log = /var/log/php/fpm.log" "error_log = /var/log/php${phpVersion}-fpm.log"

replace-file-content /etc/php/${phpVersion}/fpm/php.ini "max_execution_time = 3600" "max_execution_time = 30"
replace-file-content /etc/php/${phpVersion}/fpm/php.ini "max_input_time = 3600" "max_input_time = 60"
replace-file-content /etc/php/${phpVersion}/fpm/php.ini "max_input_vars = 100000" "; max_input_vars = 1000"
replace-file-content /etc/php/${phpVersion}/fpm/php.ini "memory_limit = 4096M" "memory_limit = 128M"
if [[ "${foreground}" == "yes" ]]; then
  # FPM logs to stderr and passes on what the workers write; without an error_log of its own, PHP writes its errors
  # to the log of FPM
  replace-file-content /etc/php/${phpVersion}/fpm/php-fpm.conf "error_log = /proc/self/fd/2" "error_log = /var/log/php/fpm.log"
  # The commented lines contain the new ones, so replace without checking whether they are there already
  replace-file-content /etc/php/${phpVersion}/fpm/pool.d/www.conf "catch_workers_output = yes" ";catch_workers_output = yes" 0
  replace-file-content /etc/php/${phpVersion}/fpm/pool.d/www.conf "decorate_workers_output = no" ";decorate_workers_output = no" 0
else
  add-file-content-after /etc/php/${phpVersion}/fpm/php.ini "error_log = /var/log/php/fpm.log" "error_log = syslog" 1
fi

replace-file-content /etc/php/${phpVersion}/fpm/pool.d/www.conf "request_terminate_timeout = 3600" ";request_terminate_timeout = 0"
replace-file-content /etc/php/${phpVersion}/fpm/pool.d/www.conf "listen = ${bindAddress}:${port}" "listen = /run/php/php${phpVersion}-fpm.sock"

update-alternatives --set php "$(which php${phpVersion})"

chown www-data: /var/www

if [[ "${foreground}" == "yes" ]]; then
  echo "Creating start script at: /usr/local/bin/php.sh"
  cat <<EOF > /usr/local/bin/php.sh
#!/usr/bin/env bash
for command in "\$@"; do
  echo "Run: \${command}"
  /bin/bash "\${command}"
done
echo "Starting PHP FPM"
mkdir -p /run/php
exec /usr/sbin/php-fpm${phpVersion} --nodaemonize --fpm-config /etc/php/${phpVersion}/fpm/php-fpm.conf
EOF
  chmod +x /usr/local/bin/php.sh
elif [[ ! -d /run/systemd/system ]]; then
  echo "Creating start script at: /usr/local/bin/php.sh"
  cat <<EOF > /usr/local/bin/php.sh
#!/usr/bin/env bash
trap stop SIGTERM SIGINT SIGQUIT SIGHUP ERR
stop() {
  echo "Stopping PHP FPM"
  cat /run/php/php${phpVersion}-fpm.pid | xargs kill -15 && until test ! -f /run/php/php${phpVersion}-fpm.pid; do sleep 1; done
  exit
}
for command in "\$@"; do
  echo "Run: \${command}"
  /bin/bash "\${command}"
done
echo "Starting PHP FPM"
mkdir -p /run/php
/usr/sbin/php-fpm${phpVersion} --fpm-config /etc/php/${phpVersion}/fpm/php-fpm.conf
tail -f /dev/null & wait \$!
EOF
  chmod +x /usr/local/bin/php.sh

  if [[ -d /usr/local/lib/start/ ]]; then
    echo "Creating start script at: /usr/local/lib/start/10-php.sh"
    cat <<EOF > /usr/local/lib/start/10-php.sh
#!/usr/bin/env bash
echo "Starting PHP FPM"
mkdir -p /run/php
/usr/sbin/php-fpm${phpVersion} --fpm-config /etc/php/${phpVersion}/fpm/php-fpm.conf
EOF
    chmod +x /usr/local/lib/start/10-php.sh
  fi

  if [[ -d /usr/local/lib/stop/ ]]; then
    echo "Creating stop script at: /usr/local/lib/stop/10-php.sh"
    cat <<EOF > /usr/local/lib/stop/10-php.sh
#!/usr/bin/env bash
echo "Stopping PHP FPM"
cat /run/php/php${phpVersion}-fpm.pid | xargs kill -15 && until test ! -f /run/php/php${phpVersion}-fpm.pid; do sleep 1; done
EOF
    chmod +x /usr/local/lib/stop/10-php.sh
  fi
else
  echo "Starting service"
  service "php${phpVersion}-fpm" start

  echo "Enabling autostart"
  systemctl enable "php${phpVersion}-fpm" --now
fi
