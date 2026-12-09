#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

Installs the PHP extensions of Magento. The PHP CLI is installed first if it is missing. By default it also compiles
mcrypt, redis and solr with PECL (with the build tools they need) and installs xmlrpc, for older Magento versions.
With --minimal yes it installs only what Magento 2.4 needs, all from the packages of the PHP version (redis
included), without build tools.

usage: ${scriptFileName} options

OPTIONS:
  --help     Show this message
  --minimal  Only the extensions of Magento 2.4, from packages (yes/no), default: no

Example: ${scriptFileName}
Example: ${scriptFileName} --minimal yes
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

minimal=
source "${cosysesPath}/prepare-parameters.sh"

if [[ "${minimal}" == 1 ]]; then
  minimal="yes"
fi

if [[ -z "${minimal}" ]]; then
  minimal="no"
fi

if [[ "${minimal}" == "no" ]]; then
  echo "Checking curl"
  test ! -e /usr/local/include/curl && ln -s /usr/include/x86_64-linux-gnu/curl /usr/local/include/curl || echo "Successful"

  install-package libpcre3-dev
  install-package zlib1g-dev
  install-package liblzma-dev
  install-package pkg-config
  install-package autogen
fi

phpVersion="${applicationVersion}"
if [[ -z "$(command -v "php${phpVersion}")" ]]; then
  cosyses \
    --applicationName "${applicationName}" \
    --applicationVersion "${applicationVersion}" \
    --type cli
fi

install-package "php${phpVersion}-bcmath"
install-package "php${phpVersion}-curl"
install-package "php${phpVersion}-gd"
install-package "php${phpVersion}-intl"
install-package "php${phpVersion}-mbstring"
install-package "php${phpVersion}-mysql"
install-package "php${phpVersion}-soap"
install-package "php${phpVersion}-xsl"
install-package "php${phpVersion}-zip"

if [[ "${minimal}" == "yes" ]]; then
  # ftp, sockets and the other extensions of php-common come with the CLI, opcache is part of PHP from 8.5 on
  if [[ "${phpVersion%%.*}" -lt 8 ]] || { [[ "${phpVersion%%.*}" -eq 8 ]] && [[ "${phpVersion#*.}" -lt 5 ]]; }; then
    install-package "php${phpVersion}-opcache"
  fi
  install-package "php${phpVersion}-redis"
else
  install-package "php${phpVersion}-xmlrpc"

  cosyses \
    --applicationName "${applicationName}" \
    --applicationVersion "${applicationVersion}" \
    --applicationScript module/mcrypt.sh

  cosyses \
    --applicationName "${applicationName}" \
    --applicationVersion "${applicationVersion}" \
    --applicationScript module/redis.sh

  cosyses \
    --applicationName "${applicationName}" \
    --applicationVersion "${applicationVersion}" \
    --applicationScript module/solr.sh
fi

if [[ -d /run/systemd/system ]]; then
  if [[ $(get-installed-package-version apache2 | wc -l) -gt 0 ]]; then
    service apache2 restart
    sleep 5
  fi

  if [[ $(get-installed-package-version nginx | wc -l) -gt 0 ]]; then
    service nginx restart
  fi
fi
