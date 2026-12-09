#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

OPTIONS:
  --help               Show this message
  --httpPort           HTTP port, default: 80
  --webPath            Web path
  --webUser            Web user, default: www-data
  --webGroup           Web group, default: www-data
  --logPath            Log path, default: /var/log/nginx
  --logLevel           Log level, default: warn
  --serverName         Server name
  --fpmHostName        Host name of PHP FPM instance, default: localhost
  --fpmHostPort        Port of PHP FPM instance, default: 9000
  --fpmIndexScript     Index script of FPM server, default: index.php
  --rootPath           Path of root, default: /
  --rootPathIndex      Index of root path, default: /index.php
  --rootPathFallback   Fallback of root path, default: /index.php?\$args
  --phpPath            Path of PHP, default: \.php$
  --application        Install configuration for this application (optional)
  --append             Append to existing configuration if configuration file already exists (yes/no), default: no
  --defaultServer      Default server of the port (yes/no), default: no
  --httpsBehindProxy   Tell PHP that the request is HTTPS (TLS ends at a proxy in front) (yes/no), default: no
  --realIpHeader       Header with the address of the visitor, e.g. CF-Connecting-IP (optional)
  --realIpFrom         Comma separated addresses or ranges of the proxies whose header is trusted,
                       default: 10.0.0.0/8,172.16.0.0/12,192.168.0.0/16
  --clientMaxBodySize  Largest request body, e.g. 40m (optional)
  --includeFile        Comma separated files with further directives of the server block (optional)
  --magentoSample      With application magento: include this nginx.conf.sample of Magento instead of the locations
                       of Cosyses, with the upstream fastcgi_backend it expects (optional)

Example: ${scriptFileName} --webPath /var/www/project01/htdocs --serverName project01.net --fpmHostName fpm
Example: ${scriptFileName} --webPath /var/www/html --serverName www.example.com --fpmHostName app --application magento --magentoSample /etc/nginx/magento.conf --realIpHeader CF-Connecting-IP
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

httpPort=
webPath=
webUser=
webGroup=
logPath=
logLevel=
serverName=
fpmHostName=
fpmHostPort=
fpmIndexScript=
rootPath=
rootPathIndex=
rootPathFallback=
phpPath=
application=
append=
defaultServer=
httpsBehindProxy=
realIpHeader=
realIpFrom=
clientMaxBodySize=
includeFile=
magentoSample=
source "${cosysesPath}/prepare-parameters.sh"

if [[ -z "${httpPort}" ]]; then
  httpPort=80
fi

if [[ -z "${webPath}" ]]; then
  echo "No web path specified!"
  exit 1
elif [[ "${webPath}" != */ ]]; then
  webPath="${webPath}/"
fi

if [[ -z "${webUser}" ]]; then
  webUser="www-data"
fi

if [[ -z "${webGroup}" ]]; then
  webGroup="www-data"
fi

if [[ -z "${logPath}" ]]; then
  logPath="/var/log/nginx"
fi

if [[ -z "${logLevel}" ]]; then
  logLevel="warn"
fi

if [[ -z "${serverName}" ]]; then
  echo "No server name specified!"
  exit 1
fi

if [[ -z "${fpmHostName}" ]]; then
  fpmHostName="localhost"
fi

if [[ -z "${fpmHostPort}" ]]; then
  fpmHostPort="9000"
fi

if [[ -z "${fpmIndexScript}" ]]; then
  fpmIndexScript="index.php"
fi

if [[ -z "${rootPath}" ]]; then
  rootPath="/"
fi

if [[ -z "${rootPathIndex}" ]]; then
  rootPathIndex="/index.php"
fi

if [[ -z "${rootPathFallback}" ]]; then
  rootPathFallback="/index.php?\$args"
fi

if [[ -z "${phpPath}" ]]; then
  phpPath="\.php\$"
fi

if [[ -z "${append}" ]]; then
  append="no"
fi

if [[ -z "${defaultServer}" ]] || [[ "${defaultServer}" == "-" ]]; then
  defaultServer="no"
fi

if [[ -z "${httpsBehindProxy}" ]] || [[ "${httpsBehindProxy}" == "-" ]]; then
  httpsBehindProxy="no"
fi

if [[ "${magentoSample}" == "-" ]] || [[ "${application}" != "magento" ]]; then
  magentoSample=
fi

if [[ "${defaultServer}" == "yes" ]]; then
  listen="${httpPort} default_server"
else
  listen="${httpPort}"
fi

cosyses \
  --applicationName "${applicationName}" \
  --applicationVersion "${applicationVersion}" \
  --applicationScript "vhost/prepare/web-path.sh" \
  --webPath "${webPath}" \
  --webUser "${webUser}" \
  --webGroup "${webGroup}"

cosyses \
  --applicationName "${applicationName}" \
  --applicationVersion "${applicationVersion}" \
  --applicationScript "vhost/prepare/log-path.sh" \
  --logPath "${logPath}" \
  --webUser "${webUser}" \
  --webGroup "${webGroup}"

cosyses \
  --applicationName "${applicationName}" \
  --applicationVersion "${applicationVersion}" \
  --applicationScript "vhost/prepare/configuration-file.sh" \
  --serverName "${serverName}" \
  --append "${append}"

configurationFile="/etc/nginx/conf.d/${serverName}.conf"

echo "Creating HTTP host at: ${configurationFile}"

if [[ -n "${magentoSample}" ]]; then
  # The locations of Magento's own nginx.conf.sample, which pass PHP to the upstream fastcgi_backend
  cat <<EOF | tee -a "${configurationFile}" > /dev/null
upstream fastcgi_backend {
  server ${fpmHostName}:${fpmHostPort};
}
server {
  listen ${listen};
  server_name ${serverName};
EOF
else
  cat <<EOF | tee -a "${configurationFile}" > /dev/null
server {
  listen ${listen};
  server_name ${serverName};
  root ${webPath};
  index ${rootPathIndex};
  error_page 500 502 503 504 /50x.html;
  location ${rootPath} {
    try_files \$uri \$uri/ ${rootPathFallback};
  }
EOF
fi

cosyses \
  --applicationName "${applicationName}" \
  --applicationVersion "${applicationVersion}" \
  --applicationScript "vhost/prepare/server-directives.sh" \
  --serverName "${serverName}" \
  --realIpHeader "${realIpHeader:--}" \
  --realIpFrom "${realIpFrom:--}" \
  --clientMaxBodySize "${clientMaxBodySize:--}" \
  --includeFile "${includeFile:--}"

if [[ -n "${magentoSample}" ]]; then
  if [[ "${httpsBehindProxy}" == "yes" ]]; then
    # The PHP locations of the sample set fastcgi_param themselves, so a param of the server block would not reach them
    >&2 echo "The option httpsBehindProxy is not supported with magentoSample, Magento uses the X-Forwarded-Proto header of the proxy"
  fi
  cat <<EOF | tee -a "${configurationFile}" > /dev/null
  set \$MAGE_ROOT ${webPath%/};
  include ${magentoSample};
EOF
else
  cosyses \
    --applicationName "${applicationName}" \
    --applicationVersion "${applicationVersion}" \
    --applicationScript "vhost/server/fpm.sh" \
    --serverName "${serverName}" \
    --fpmHostName "${fpmHostName}" \
    --fpmHostPort "${fpmHostPort}" \
    --fpmIndexScript "${fpmIndexScript}" \
    --phpPath "${phpPath}" \
    --httpsBehindProxy "${httpsBehindProxy}"

  if [[ -n "${application}" ]] && [[ "${application}" != "no" ]]; then
    cosyses \
      --applicationName "${applicationName}" \
      --applicationVersion "${applicationVersion}" \
      --applicationScript "vhost/server/${application}.sh" \
      --serverName "${serverName}" \
      --webPath "${webPath}" \
      --fpmHostName "${fpmHostName}" \
      --fpmHostPort "${fpmHostPort}" \
      --fpmIndexScript "${fpmIndexScript}"
  fi
fi

cat <<EOF | tee -a "${configurationFile}" > /dev/null
  error_log ${logPath}/${serverName}-nginx-http-error.log ${logLevel};
  access_log ${logPath}/${serverName}-nginx-http-access.log;
}
EOF
