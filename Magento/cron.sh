#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

Runs the cron jobs of a Magento 2 shop: installs cron if it is missing (cosyses Cron) and adds a job that runs
bin/magento cron:run every minute as the user of the shop, with its output in var/log/magento.cron.log. The job does
nothing as long as Magento is not installed (no app/etc/env.php), so it can be added before the installation. Can be
run again, the job is replaced.

usage: ${scriptFileName} options

OPTIONS:
  --help     Show this message
  --appPath  Path of the Magento installation, default: /var/www/magento/htdocs
  --user     System user who owns the installation and runs bin/magento, default: www-data
  --name     Name of the job in /etc/cron.d, default: magento
  --php      PHP binary, default: php

Example: ${scriptFileName} --appPath /var/www/magento --user www-data
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

appPath=
user=
name=
php=
source "${cosysesPath}/prepare-parameters.sh"

if [[ -z "${appPath}" ]]; then
  appPath="/var/www/magento/htdocs"
fi

if [[ -z "${user}" ]]; then
  user="www-data"
fi

if [[ -z "${name}" ]]; then
  name="magento"
fi

if [[ -z "${php}" ]]; then
  php="php"
fi

if ! id "${user}" > /dev/null 2>&1; then
  >&2 echo "User not found: ${user}"
  exit 1
fi

if [[ ! -d /etc/cron.d ]] || { [[ ! -x "$(command -v cron)" ]] && [[ ! -x "$(command -v crond)" ]]; }; then
  cosyses --applicationName Cron
fi

logPath="${appPath}/var/log"
if [[ -d "${appPath}" ]] && [[ ! -d "${logPath}" ]]; then
  echo "Creating log path: ${logPath}"
  mkdir -p "${logPath}"
  chown "${user}:$(id -gn "${user}")" "${appPath}/var" "${logPath}"
fi

# cron:run prints "Ran jobs by schedule." every minute, only other output goes into the log
cosyses \
  --applicationName Cron \
  --applicationScript job.sh \
  --name "${name}" \
  --user "${user}" \
  --command "cd ${appPath} && test -f app/etc/env.php && ${php} bin/magento cron:run | grep -v 'Ran jobs by schedule'" \
  --output "${logPath}/magento.cron.log"

# job.sh restarts a running cron, a container whose start scripts ran before cron was installed starts it here
if ! pgrep -x cron > /dev/null && ! pgrep -x crond > /dev/null; then
  if [[ -x /usr/local/lib/start/20-cron.sh ]]; then
    /usr/local/lib/start/20-cron.sh
  elif [[ -f /etc/init.d/cron ]]; then
    service cron start
  fi
fi
