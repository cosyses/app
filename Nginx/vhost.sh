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
  --help                      Show this message
  --httpPort                  HTTP port, default: 80
  --sslPort                   SSL port, default: 443
  --webPath                   Web path, required if no proxy data
  --webUser                   Web user, default: www-data
  --webGroup                  Web group, default: www-data
  --proxyHostPath             Proxy host path (optional), default: /
  --proxyProtocol             Proxy protocol (optional), default: http
  --proxyHost                 Proxy host (optional)
  --proxyPort                 Proxy port (optional), default: 80 (http) or 443 (https)
  --proxyPath                 Proxy path (optional), default: /
  --logPath                   Log path, default: /var/log/nginx
  --logLevel                  Log level, default: warn
  --serverName                Server name
  --sslTerminated             SSL terminated (yes/no), default: no
  --forceSsl                  Force SSL (yes/no), default: yes
  --basicAuthUserName         Basic auth user name (optional)
  --basicAuthPassword         Basic auth password (optional)
  --basicAuthUserFilePath     Basic auth user file path (optional), default: /var/www
  --fpmHostName               Host name of PHP FPM instance
  --fpmHostPort               Port of PHP FPM instance, default: 9000
  --fpmIndexScript            Index script of FPM server, default: index.php
  --rootPath                  Path of root, default: /
  --rootPathIndex             Index of root path, default: /index.php (index.php with application magento)
  --rootPathFallback          Fallback of root path, default: /index.php?\$args
  --phpPath                   Path of PHP, default: \.php$
  --redirectTargetProtocol    Protocol of redirect target, default: https
  --redirectTargetServerName  Server name of target
  --application               Install configuration for this application
  --overwrite                 Overwrite existing files (yes/no), default: no
  --defaultServer             Default server of the HTTP port, HTTP with FPM only (yes/no), default: no
  --httpsBehindProxy          Tell PHP that the request is HTTPS (TLS ends at a proxy in front), HTTP with FPM only
                              (yes/no), default: no
  --realIpHeader              Header with the address of the visitor, e.g. CF-Connecting-IP, HTTP with FPM only
                              (optional)
  --realIpFrom                Comma separated addresses or ranges of the proxies whose header is trusted,
                              default: 10.0.0.0/8,172.16.0.0/12,192.168.0.0/16
  --clientMaxBodySize         Largest request body, e.g. 40m, HTTP with FPM only (optional)
  --includeFile               Comma separated files with further directives of the server block, HTTP with FPM and
                              HTTP redirect only (optional)
  --magentoSample             With application magento: include this nginx.conf.sample of Magento instead of the
                              locations of Cosyses, HTTP with FPM only (optional)

Example: ${scriptFileName} --webPath /var/www/project01/htdocs --serverName project01.net --sslTerminated no --forceSsl yes
Example: ${scriptFileName} --webPath /var/www/html --serverName www.example.com --sslTerminated yes --forceSsl no --fpmHostName app --application magento --magentoSample /etc/nginx/magento.conf --realIpHeader CF-Connecting-IP --defaultServer yes
Example: ${scriptFileName} --serverName example.com --sslTerminated yes --redirectTargetServerName www.example.com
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
sslPort=
webPath=
webUser=
webGroup=
proxyHostPath=
proxyProtocol=
proxyHost=
proxyPort=
proxyPath=
logPath=
logLevel=
serverName=
sslTerminated=
forceSsl=
basicAuthUserName=
basicAuthPassword=
basicAuthUserFilePath=
fpmHostName=
fpmHostPort=
fpmIndexScript=
rootPath=
rootPathIndex=
rootPathFallback=
phpPath=
redirectTargetProtocol=
redirectTargetServerName=
application=
overwrite=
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

if [[ -z "${sslPort}" ]]; then
  sslPort=443
fi

if [[ -z "${redirectTargetProtocol}" ]]; then
  redirectTargetProtocol="https"
fi

if [[ -z "${webPath}" ]] || [[ "${webPath}" == "-" ]]; then
  if [[ -z "${proxyHost}" ]] || [[ "${proxyHost}" == "-" ]]; then
    if [[ -z "${redirectTargetServerName}" ]] || [[ "${redirectTargetServerName}" == "-" ]]; then
      echo "No web path, proxy or redirect specified!"
      exit 1
    else
      webPath="-"
      forceSsl="no"
    fi
  else
    webPath="-"
  fi
elif [[ "${webPath}" != */ ]]; then
  webPath="${webPath}/"
fi

if [[ -z "${webUser}" ]]; then
  webUser="www-data"
fi

if [[ -z "${webGroup}" ]]; then
  webGroup="www-data"
fi

if [[ -z "${proxyHostPath}" ]]; then
  proxyHostPath="/"
fi

if [[ -z "${proxyProtocol}" ]]; then
  proxyProtocol="http"
fi

if [[ -z "${proxyHost}" ]]; then
  proxyHost="-"
fi

if [[ -z "${proxyPort}" ]]; then
  if [[ "${proxyProtocol}" == "http" ]]; then
    proxyPort=80
  elif [[ "${proxyProtocol}" == "https" ]]; then
    proxyPort=443
  else
    proxyPort="-"
  fi
fi

if [[ -z "${proxyPath}" ]] || [[ "${proxyPath}" == "-" ]]; then
  proxyPath="/"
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

if [[ -z "${sslTerminated}" ]]; then
  sslTerminated="no"
fi

if [[ -z "${forceSsl}" ]]; then
  forceSsl="yes"
fi

if [[ -z "${basicAuthUserName}" ]]; then
  basicAuthUserName="-"
fi

if [[ -z "${basicAuthPassword}" ]]; then
  basicAuthPassword="-"
fi

if [[ -z "${basicAuthUserFilePath}" ]]; then
  basicAuthUserFilePath="/var/www"
fi

if [[ -z "${fpmHostPort}" ]]; then
  fpmHostPort="9000"
fi

if [[ -z "${fpmIndexScript}" ]]; then
  fpmIndexScript="index.php"
fi

# The paths are passed on to the vhost scripts as they are: cosyses keeps $ and backslashes in option values
if [[ -z "${rootPath}" ]]; then
  rootPath="/"
fi

if [[ -z "${rootPathIndex}" ]]; then
  if [[ "${application}" == "magento" ]]; then
    # The internal redirect of an absolute index (/index.php) ends in the location that denies other PHP files (403)
    rootPathIndex="index.php"
  else
    rootPathIndex="/index.php"
  fi
fi

if [[ -z "${rootPathFallback}" ]]; then
  rootPathFallback="/index.php?\$args"
fi

if [[ -z "${phpPath}" ]]; then
  if [[ "${application}" == "magento" ]]; then
    phpPath="(index|get|static|report|404|503)\.php\$"
  else
    phpPath="\.php\$"
  fi
fi

if [[ -z "${application}" ]]; then
  application="no"
fi

if [[ -z "${overwrite}" ]]; then
  overwrite="no"
fi

if [[ "${overwrite}" == 1 ]]; then
  overwrite="yes"
fi

cosyses \
  --applicationName "${applicationName}" \
  --applicationVersion "${applicationVersion}" \
  --applicationScript "vhost/prepare/configuration-file.sh" \
  --serverName "${serverName}" \
  --overwrite "${overwrite}"

if [[ ${forceSsl} == "yes" ]]; then
  if [[ ${sslTerminated} == "yes" ]]; then
    if [[ -n "${basicAuthUserName}" ]] && [[ "${basicAuthUserName}" != "-" ]]; then
      cosyses \
        --applicationName "${applicationName}" \
        --applicationVersion "${applicationVersion}" \
        --applicationScript "vhost/force-ssl-terminated-basic-auth.sh" \
        --httpPort "${httpPort}" \
        --sslPort "${sslPort}" \
        --webPath "${webPath}" \
        --webUser "${webUser}" \
        --webGroup "${webGroup}" \
        --logPath "${logPath}" \
        --logLevel "${logLevel}" \
        --serverName "${serverName}" \
        --basicAuthUserName "${basicAuthUserName}" \
        --basicAuthPassword "${basicAuthPassword}" \
        --basicAuthUserFilePath "${basicAuthUserFilePath}" \
        --append yes
    else
      cosyses \
        --applicationName "${applicationName}" \
        --applicationVersion "${applicationVersion}" \
        --applicationScript "vhost/force-ssl-terminated.sh" \
        --httpPort "${httpPort}" \
        --sslPort "${sslPort}" \
        --webPath "${webPath}" \
        --webUser "${webUser}" \
        --webGroup "${webGroup}" \
        --logPath "${logPath}" \
        --logLevel "${logLevel}" \
        --serverName "${serverName}" \
        --append yes
    fi
  else
    if [[ -n "${basicAuthUserName}" ]] && [[ "${basicAuthUserName}" != "-" ]]; then
      cosyses \
        --applicationName "${applicationName}" \
        --applicationVersion "${applicationVersion}" \
        --applicationScript "vhost/force-ssl-basic-auth.sh" \
        --httpPort "${httpPort}" \
        --sslPort "${sslPort}" \
        --webUser "${webUser}" \
        --webGroup "${webGroup}" \
        --logPath "${logPath}" \
        --logLevel "${logLevel}" \
        --serverName "${serverName}" \
        --basicAuthUserName "${basicAuthUserName}" \
        --basicAuthPassword "${basicAuthPassword}" \
        --basicAuthUserFilePath "${basicAuthUserFilePath}" \
        --append yes
    else
      cosyses \
        --applicationName "${applicationName}" \
        --applicationVersion "${applicationVersion}" \
        --applicationScript "vhost/force-ssl.sh" \
        --httpPort "${httpPort}" \
        --sslPort "${sslPort}" \
        --webUser "${webUser}" \
        --webGroup "${webGroup}" \
        --logPath "${logPath}" \
        --logLevel "${logLevel}" \
        --serverName "${serverName}" \
        --append yes
    fi
  fi
else
  if [[ -n "${proxyHost}" ]] && [[ "${proxyHost}" != "-" ]]; then
    if [[ -n "${basicAuthUserName}" ]] && [[ "${basicAuthUserName}" != "-" ]]; then
      cosyses \
        --applicationName "${applicationName}" \
        --applicationVersion "${applicationVersion}" \
        --applicationScript "vhost/http-proxy-basic-auth.sh" \
        --httpPort "${httpPort}" \
        --webUser "${webUser}" \
        --webGroup "${webGroup}" \
        --proxyHostPath "${proxyHostPath}" \
        --proxyProtocol "${proxyProtocol}" \
        --proxyHost "${proxyHost}" \
        --proxyPort "${proxyPort}" \
        --proxyPath "${proxyPath}" \
        --logPath "${logPath}" \
        --logLevel "${logLevel}" \
        --serverName "${serverName}" \
        --basicAuthUserName "${basicAuthUserName}" \
        --basicAuthPassword "${basicAuthPassword}" \
        --basicAuthUserFilePath "${basicAuthUserFilePath}" \
        --append yes
    else
      cosyses \
        --applicationName "${applicationName}" \
        --applicationVersion "${applicationVersion}" \
        --applicationScript "vhost/http-proxy.sh" \
        --httpPort "${httpPort}" \
        --webUser "${webUser}" \
        --webGroup "${webGroup}" \
        --proxyHostPath "${proxyHostPath}" \
        --proxyProtocol "${proxyProtocol}" \
        --proxyHost "${proxyHost}" \
        --proxyPort "${proxyPort}" \
        --proxyPath "${proxyPath}" \
        --logPath "${logPath}" \
        --logLevel "${logLevel}" \
        --serverName "${serverName}" \
        --append yes
    fi
  else
    if [[ -n "${basicAuthUserName}" ]] && [[ "${basicAuthUserName}" != "-" ]]; then
      if [[ -n "${fpmHostName}" ]] && [[ "${fpmHostName}" != "-" ]] && [[ -n "${fpmHostPort}" ]] && [[ "${fpmHostPort}" != "-" ]]; then
        cosyses \
          --applicationName "${applicationName}" \
          --applicationVersion "${applicationVersion}" \
          --applicationScript "vhost/http-path-fpm-basic-auth.sh" \
          --httpPort "${httpPort}" \
          --webPath "${webPath}" \
          --webUser "${webUser}" \
          --webGroup "${webGroup}" \
          --logPath "${logPath}" \
          --logLevel "${logLevel}" \
          --serverName "${serverName}" \
          --fpmHostName "${fpmHostName}" \
          --fpmHostPort "${fpmHostPort}" \
          --fpmIndexScript "${fpmIndexScript}" \
          --rootPath "${rootPath}" \
          --rootPathIndex "${rootPathIndex}" \
          --rootPathFallback "${rootPathFallback}" \
          --basicAuthUserName "${basicAuthUserName}" \
          --basicAuthPassword "${basicAuthPassword}" \
          --basicAuthUserFilePath "${basicAuthUserFilePath}" \
          --application "${application}" \
          --append yes
      else
        cosyses \
          --applicationName "${applicationName}" \
          --applicationVersion "${applicationVersion}" \
          --applicationScript "vhost/http-path-basic-auth.sh" \
          --httpPort "${httpPort}" \
          --webPath "${webPath}" \
          --webUser "${webUser}" \
          --webGroup "${webGroup}" \
          --logPath "${logPath}" \
          --logLevel "${logLevel}" \
          --serverName "${serverName}" \
          --basicAuthUserName "${basicAuthUserName}" \
          --basicAuthPassword "${basicAuthPassword}" \
          --basicAuthUserFilePath "${basicAuthUserFilePath}" \
          --append yes
      fi
    else
      if [[ -n "${fpmHostName}" ]] && [[ "${fpmHostName}" != "-" ]] && [[ -n "${fpmHostPort}" ]] && [[ "${fpmHostPort}" != "-" ]]; then
        cosyses \
          --applicationName "${applicationName}" \
          --applicationVersion "${applicationVersion}" \
          --applicationScript "vhost/http-path-fpm.sh" \
          --httpPort "${httpPort}" \
          --webPath "${webPath}" \
          --webUser "${webUser}" \
          --webGroup "${webGroup}" \
          --logPath "${logPath}" \
          --logLevel "${logLevel}" \
          --serverName "${serverName}" \
          --fpmHostName "${fpmHostName}" \
          --fpmHostPort "${fpmHostPort}" \
          --fpmIndexScript "${fpmIndexScript}" \
          --rootPath "${rootPath}" \
          --rootPathIndex "${rootPathIndex}" \
          --rootPathFallback "${rootPathFallback}" \
          --application "${application}" \
          --defaultServer "${defaultServer:--}" \
          --httpsBehindProxy "${httpsBehindProxy:--}" \
          --realIpHeader "${realIpHeader:--}" \
          --realIpFrom "${realIpFrom:--}" \
          --clientMaxBodySize "${clientMaxBodySize:--}" \
          --includeFile "${includeFile:--}" \
          --magentoSample "${magentoSample:--}" \
          --append yes
      else
        if [[ -n "${redirectTargetProtocol}" ]] && [[ "${redirectTargetProtocol}" != "-" ]] && [[ -n "${redirectTargetServerName}" ]] && [[ "${redirectTargetServerName}" != "-" ]]; then
          cosyses \
            --applicationName "${applicationName}" \
            --applicationVersion "${applicationVersion}" \
            --applicationScript "vhost/http-redirect.sh" \
            --httpPort "${httpPort}" \
            --webUser "${webUser}" \
            --webGroup "${webGroup}" \
            --logPath "${logPath}" \
            --logLevel "${logLevel}" \
            --serverName "${serverName}" \
            --redirectTargetProtocol "${redirectTargetProtocol}" \
            --redirectTargetServerName "${redirectTargetServerName}" \
            --includeFile "${includeFile:--}" \
            --append yes
        else
          cosyses \
            --applicationName "${applicationName}" \
            --applicationVersion "${applicationVersion}" \
            --applicationScript "vhost/http-path.sh" \
            --httpPort "${httpPort}" \
            --webPath "${webPath}" \
            --webUser "${webUser}" \
            --webGroup "${webGroup}" \
            --logPath "${logPath}" \
            --logLevel "${logLevel}" \
            --serverName "${serverName}" \
            --append yes
        fi
      fi
    fi
  fi
fi

if [[ ${sslTerminated} == "no" ]]; then
  if [[ -n "${proxyHost}" ]] && [[ "${proxyHost}" != "-" ]]; then
    if [[ -n "${basicAuthUserName}" ]] && [[ "${basicAuthUserName}" != "-" ]]; then
      cosyses \
        --applicationName "${applicationName}" \
        --applicationVersion "${applicationVersion}" \
        --applicationScript "vhost/ssl-proxy-basic-auth.sh" \
        --sslPort "${sslPort}" \
        --webUser "${webUser}" \
        --webGroup "${webGroup}" \
        --proxyHostPath "${proxyHostPath}" \
        --proxyProtocol "${proxyProtocol}" \
        --proxyHost "${proxyHost}" \
        --proxyPort "${proxyPort}" \
        --proxyPath "${proxyPath}" \
        --logPath "${logPath}" \
        --logLevel "${logLevel}" \
        --serverName "${serverName}" \
        --basicAuthUserName "${basicAuthUserName}" \
        --basicAuthPassword "${basicAuthPassword}" \
        --basicAuthUserFilePath "${basicAuthUserFilePath}" \
        --append yes
    else
      cosyses \
        --applicationName "${applicationName}" \
        --applicationVersion "${applicationVersion}" \
        --applicationScript "vhost/ssl-proxy.sh" \
        --sslPort "${sslPort}" \
        --webUser "${webUser}" \
        --webGroup "${webGroup}" \
        --proxyHostPath "${proxyHostPath}" \
        --proxyProtocol "${proxyProtocol}" \
        --proxyHost "${proxyHost}" \
        --proxyPort "${proxyPort}" \
        --proxyPath "${proxyPath}" \
        --logPath "${logPath}" \
        --logLevel "${logLevel}" \
        --serverName "${serverName}" \
        --append yes
    fi
  else
    if [[ -n "${basicAuthUserName}" ]] && [[ "${basicAuthUserName}" != "-" ]]; then
      if [[ -n "${fpmHostName}" ]] && [[ "${fpmHostName}" != "-" ]] && [[ -n "${fpmHostPort}" ]] && [[ "${fpmHostPort}" != "-" ]]; then
        cosyses \
          --applicationName "${applicationName}" \
          --applicationVersion "${applicationVersion}" \
          --applicationScript "vhost/ssl-path-fpm-basic-auth.sh" \
          --sslPort "${sslPort}" \
          --webPath "${webPath}" \
          --webUser "${webUser}" \
          --webGroup "${webGroup}" \
          --logPath "${logPath}" \
          --logLevel "${logLevel}" \
          --serverName "${serverName}" \
          --fpmHostName "${fpmHostName}" \
          --fpmHostPort "${fpmHostPort}" \
          --fpmIndexScript "${fpmIndexScript}" \
          --rootPath "${rootPath}" \
          --rootPathIndex "${rootPathIndex}" \
          --rootPathFallback "${rootPathFallback}" \
          --phpPath "${phpPath}" \
          --basicAuthUserName "${basicAuthUserName}" \
          --basicAuthPassword "${basicAuthPassword}" \
          --basicAuthUserFilePath "${basicAuthUserFilePath}" \
          --application "${application}" \
          --append yes
      else
        cosyses \
          --applicationName "${applicationName}" \
          --applicationVersion "${applicationVersion}" \
          --applicationScript "vhost/ssl-path-basic-auth.sh" \
          --sslPort "${sslPort}" \
          --webPath "${webPath}" \
          --webUser "${webUser}" \
          --webGroup "${webGroup}" \
          --logPath "${logPath}" \
          --logLevel "${logLevel}" \
          --serverName "${serverName}" \
          --basicAuthUserName "${basicAuthUserName}" \
          --basicAuthPassword "${basicAuthPassword}" \
          --basicAuthUserFilePath "${basicAuthUserFilePath}" \
          --append yes
      fi
    else
      if [[ -n "${fpmHostName}" ]] && [[ "${fpmHostName}" != "-" ]] && [[ -n "${fpmHostPort}" ]] && [[ "${fpmHostPort}" != "-" ]]; then
        cosyses \
          --applicationName "${applicationName}" \
          --applicationVersion "${applicationVersion}" \
          --applicationScript "vhost/ssl-path-fpm.sh" \
          --sslPort "${sslPort}" \
          --webPath "${webPath}" \
          --webUser "${webUser}" \
          --webGroup "${webGroup}" \
          --logPath "${logPath}" \
          --logLevel "${logLevel}" \
          --serverName "${serverName}" \
          --fpmHostName "${fpmHostName}" \
          --fpmHostPort "${fpmHostPort}" \
          --fpmIndexScript "${fpmIndexScript}" \
          --rootPath "${rootPath}" \
          --rootPathIndex "${rootPathIndex}" \
          --rootPathFallback "${rootPathFallback}" \
          --rootPath "${rootPath}" \
          --rootPathIndex "${rootPathIndex}" \
          --rootPathFallback "${rootPathFallback}" \
          --phpPath "${phpPath}" \
          --application "${application}" \
          --append yes
      else
        if [[ -n "${redirectTargetProtocol}" ]] && [[ "${redirectTargetProtocol}" != "-" ]] && [[ -n "${redirectTargetServerName}" ]] && [[ "${redirectTargetServerName}" != "-" ]]; then
          cosyses \
            --applicationName "${applicationName}" \
            --applicationVersion "${applicationVersion}" \
            --applicationScript "vhost/ssl-redirect.sh" \
            --sslPort "${sslPort}" \
            --webUser "${webUser}" \
            --webGroup "${webGroup}" \
            --logPath "${logPath}" \
            --logLevel "${logLevel}" \
            --serverName "${serverName}" \
            --redirectTargetProtocol "${redirectTargetProtocol}" \
            --redirectTargetServerName "${redirectTargetServerName}" \
            --append yes
        else
          cosyses \
            --applicationName "${applicationName}" \
            --applicationVersion "${applicationVersion}" \
            --applicationScript "vhost/ssl-path.sh" \
            --sslPort "${sslPort}" \
            --webPath "${webPath}" \
            --webUser "${webUser}" \
            --webGroup "${webGroup}" \
            --logPath "${logPath}" \
            --logLevel "${logLevel}" \
            --serverName "${serverName}" \
            --append yes
        fi
      fi
    fi
  fi
fi

# systemd when it runs (a server), otherwise reload a running Nginx (a container; a docker build has none)
if [[ -d /run/systemd/system ]]; then
  echo "Restarting Nginx"
  service nginx restart
elif pgrep -x nginx >/dev/null; then
  echo "Reloading Nginx"
  nginx -s reload
fi
