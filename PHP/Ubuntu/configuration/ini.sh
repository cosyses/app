#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

Adds an ini file of the application's own settings (memory_limit, max_execution_time, upload sizes, OPcache …) to the
PHP version's CLI, FPM and Apache module (if installed) as conf.d/<priority>-<name>.ini, read after the distribution's
files, so the same file sets up a server, a container and its image alike. The PHP CLI is installed first if it is
missing. FPM and Apache are restarted (reloaded in containers).

usage: ${scriptFileName} options

OPTIONS:
  --help      Show this message
  --file      Path of the ini file to add
  --name      Name of the file in conf.d, default: the file's name without .ini
  --priority  Prefix that orders the file among the others, default: 99
  --sapi      Comma separated list of cli, fpm and apache2, default: each one installed

Example: ${scriptFileName} --file /var/www/project/docker/php.ini --name app
Example: ${scriptFileName} --file /var/www/project/docker/dev/php-fpm.ini --name dev --sapi fpm
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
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

file=
name=
priority=
sapi=
source "${cosysesPath}/prepare-parameters.sh"

if [[ -z "${file}" ]]; then
  >&2 echo "No ini file specified!"
  usage
  exit 1
fi

if [[ ! -f "${file}" ]]; then
  >&2 echo "Ini file not found: ${file}"
  exit 1
fi

if [[ -z "${name}" ]]; then
  name=$(basename "${file}" .ini)
fi

if [[ -z "${priority}" ]]; then
  priority="99"
fi

if [[ -z "${sapi}" ]]; then
  sapi="cli,fpm,apache2"
fi

phpVersion="${applicationVersion}"
if [[ -z "$(command -v "php${phpVersion}")" ]]; then
  cosyses \
    --applicationName "${applicationName}" \
    --applicationVersion "${applicationVersion}" \
    --type cli
fi

IFS=',' read -r -a sapis <<< "${sapi}"
for sapiName in "${sapis[@]}"; do
  configurationPath="/etc/php/${phpVersion}/${sapiName}/conf.d"
  if [[ ! -d "${configurationPath}" ]]; then
    continue
  fi
  configurationFile="${configurationPath}/${priority}-${name}.ini"
  echo "Copying ${file} to: ${configurationFile}"
  cp "${file}" "${configurationFile}"
  chmod 644 "${configurationFile}"
done

if [[ ! -d /run/systemd/system ]]; then
  fpmPid=$(pgrep -f "php-fpm: master process.*/${phpVersion}/" || true)
  if [[ -n "${fpmPid}" ]]; then
    echo "Reloading PHP FPM"
    kill -USR2 "${fpmPid}"
  fi
  if [[ -d "/etc/php/${phpVersion}/apache2" ]] && pgrep -x apache2 >/dev/null; then
    echo "Reloading Apache"
    apache2ctl graceful
  fi
else
  if [[ -d "/etc/php/${phpVersion}/fpm" ]]; then
    echo "Restarting PHP FPM"
    service "php${phpVersion}-fpm" restart
  fi
  if [[ -d "/etc/php/${phpVersion}/apache2" ]] && [[ -n "$(command -v apache2)" ]]; then
    echo "Restarting Apache"
    service apache2 restart
  fi
fi
