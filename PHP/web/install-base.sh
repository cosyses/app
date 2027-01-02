#!/bin/bash -e

# Creates and runs a web application written in PHP. Sourced by the version specific install.sh of a framework (e.g.
# Slim/4.16/Ubuntu/install.sh), which sets before:
#   phpFramework           name of the framework and its directory, e.g. Slim
#   phpFrameworkVersion    version of the framework (major.minor), e.g. 4.16
#   phpFrameworkPhpVersion oldest PHP version a new project runs with, e.g. 8.2
#   phpExtensions          comma separated PHP extensions the framework needs, e.g. mbstring,xml
#   phpPublicPath          directory in the project with index.php, e.g. public
#   phpVariables           variables written to .env, only for the usage text
#   frameworkName          default name of the service, the database and its user, e.g. slim
# and defines the functions:
#   createProjectCommand   prints the command that creates the project in the directory "project"
#   configureProject       writes the settings of the framework with setEnvValue
#   developmentCommand     prints the command of the development server
# and, if needed:
#   prepareProject         prepares the installed project, e.g. migrates the database
#   installVariables       prints variables for the installation of the packages, e.g. APP_ENV=prod
#   productionCommand      prints the command of the server in production, for a framework with a server of its own
#                          instead of PHP-FPM behind Nginx
#   phpEnvFile (variable)  name of the file for the settings, default: .env
#   phpPort (variable)     default HTTP port, default: 8080
#   phpFrameworkNewestPhpVersion (variable)  newest PHP version an older framework runs with, e.g. 8.4
#   phpDemoPath (variable) directory with the demo application of an older version, default: demo
#   phpDemoChanges (variable)  directory with the files of the demo application another version needs, added after it
#   frameworkOutdated (variable)  see Cosyses/framework.sh. Composer refuses versions with known vulnerabilities, it only
#                          creates a new project with them if this is set
# The files in demo/ in the directory of the framework are added to a new project with the demo application.

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Creates a project with the PHP framework ${phpFramework} in a directory, or takes over the project the directory already
has. Installs its packages, writes its settings to ${phpEnvFile:-.env} and runs it as a service. PHP and Composer have to be installed
$(if [[ "${ownServer}" == "yes" ]]; then cat << EOT
(cosyses PHP ${phpFrameworkNewestPhpVersion:-8.5}, cosyses Composer 2.10). PHP extensions are installed if they are missing. ${phpFramework} has a server of its
own, it needs neither Nginx nor PHP-FPM.
EOT
else cat << EOT
(cosyses PHP ${phpFrameworkNewestPhpVersion:-8.5}, cosyses Composer 2.10), the production mode also needs Nginx (cosyses Nginx 1.30). PHP-FPM and PHP
extensions are installed if they are missing.
EOT
fi)

The variables in ${phpEnvFile:-.env} are exported to the application (the file is read by bash): ${phpVariables}.

OPTIONS:
  --help              Show this message
  --appPath           Directory of the project
  --user              System user who owns the project and runs it, default: the owner of the directory, www-data if it
                      is root or the directory does not exist
$(if [[ "${ownServer}" == "yes" ]]; then cat << EOT
  --mode              production or development (the server restarts after changes), default: production
EOT
else cat << EOT
  --mode              production (PHP-FPM behind Nginx) or development (development server, changes are visible with
                      the next request), default: production
EOT
fi)
  --hostName          Host name of the application, default: localhost
  --port              HTTP port, default: ${phpPort:-8080}$(if [[ "${ownServer}" != "yes" ]]; then cat << EOT

  --fpmPort           Port of PHP-FPM on 127.0.0.1 in production mode, default: 9001 (9000 is that of cosyses PHP)
EOT
fi)
  --databaseHost      PostgreSQL host, default: none, the demo uses SQLite then
  --databasePort      PostgreSQL port, default: 5432
  --databaseName      Database name, default: ${frameworkName}
  --databaseUser      Database user, default: ${frameworkName}
  --databasePassword  Database password
  --demo              Create a new project with a demo start page and a form, which keeps its entries in the database
                      (yes/no), default: no
  --serviceName       Name of the service, default: ${frameworkName}, "-" for no service
  --start             Start (or restart) the service now (yes/no), default: yes

Example: ${scriptFileName} --appPath /var/www/${frameworkName} --port ${phpPort:-8080}
EOF
}

ownServer="no"
if [[ "$(type -t productionCommand)" == "function" ]]; then
  ownServer="yes"
fi

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

if [[ -z "${phpFramework}" ]] || [[ -z "${phpFrameworkVersion}" ]] || [[ -z "${phpFrameworkPhpVersion}" ]] || [[ -z "${phpPublicPath}" ]]; then
  >&2 echo "No framework, version, PHP version and public path specified!"
  echo ""
  exit 1
fi

appPath=
user=
mode=
hostName=
port=
fpmPort=
databaseHost=
databasePort=
databaseName=
databaseUser=
databasePassword=
demo=
serviceName=
start=
source "${cosysesPath}/prepare-parameters.sh"

frameworkPort="${phpPort:-8080}"
source "${cosysesPath}/Cosyses/framework.sh"
envFile="${appPath}/${phpEnvFile:-.env}"

if [[ -z "${fpmPort}" ]]; then
  fpmPort="9001"
fi

phpVersion=$(php -r 'echo PHP_MAJOR_VERSION . "." . PHP_MINOR_VERSION;' 2>/dev/null || true)
if [[ -z "${phpVersion}" ]] || [[ "$(printf '%s\n' "${phpFrameworkPhpVersion}" "${phpVersion}" | sort -V | head -n 1)" != "${phpFrameworkPhpVersion}" ]]; then
  >&2 echo "${phpFramework} ${phpFrameworkVersion} needs PHP ${phpFrameworkPhpVersion} or newer, install it first (e.g. cosyses PHP ${phpFrameworkNewestPhpVersion:-8.5})"
  exit 1
fi
if [[ -n "${phpFrameworkNewestPhpVersion}" ]] && [[ "$(printf '%s\n' "${phpFrameworkNewestPhpVersion}" "${phpVersion}" | sort -V | tail -n 1)" != "${phpFrameworkNewestPhpVersion}" ]]; then
  >&2 echo "${phpFramework} ${phpFrameworkVersion} does not work with PHP ${phpVersion}, it needs PHP ${phpFrameworkNewestPhpVersion} or older (cosyses PHP ${phpFrameworkNewestPhpVersion})"
  exit 1
fi

if [[ ! -x "$(command -v composer)" ]]; then
  >&2 echo "Composer not found, install it first (cosyses Composer 2.10)"
  exit 1
fi

behindNginx="no"
if [[ "${mode}" == "production" ]] && [[ "${serviceName}" != "-" ]] && [[ "${ownServer}" == "no" ]]; then
  behindNginx="yes"
fi

if [[ "${behindNginx}" == "yes" ]]; then
  if [[ ! -x "$(command -v nginx)" ]]; then
    >&2 echo "The production mode needs Nginx, install it first (cosyses Nginx 1.30)"
    exit 1
  fi
  if [[ ! -x "$(command -v "php-fpm${phpVersion}")" ]]; then
    cosyses \
      --applicationName PHP \
      --applicationVersion "${phpVersion}" \
      --type fpm
  fi
fi

if [[ -n "${databaseHost}" ]]; then
  phpExtensions+=",pgsql"
fi
if [[ "${demo}" == "yes" ]]; then
  # Its tests always use SQLite
  phpExtensions+=",sqlite3"
fi
cosyses \
  --applicationName PHP \
  --applicationVersion "${phpVersion}" \
  --applicationScript extension.sh \
  --extensions "${phpExtensions#,}"

createCommand=$(createProjectCommand)
if [[ "${demo}" == "yes" ]]; then
  createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/${phpFramework}/${phpDemoPath:-demo}")/. project/"
  if [[ -n "${phpDemoChanges}" ]]; then
    createCommand+=" && cp -r $(printf '%q' "${cosysesPath}/${phpFramework}/${phpDemoChanges}")/. project/"
  fi
fi
if [[ -n "${frameworkOutdated}" ]]; then
  createCommand="export COMPOSER_NO_SECURITY_BLOCKING=1 && ${createCommand}"
fi

composerInstall="composer install --no-interaction"
if [[ "${mode}" == "production" ]]; then
  composerInstall+=" --no-dev --optimize-autoloader"
fi
if [[ "$(type -t installVariables)" == "function" ]]; then
  composerInstall="env $(installVariables) ${composerInstall}"
fi

cosyses \
  --applicationName Cosyses \
  --applicationScript create-project.sh \
  --appPath "${appPath}" \
  --projectFile composer.json \
  --createCommand "${createCommand}" \
  --installCommand "${composerInstall}" \
  --user "${user}"

createEnvFile
configureProject

waitForDatabase

if [[ "$(type -t prepareProject)" == "function" ]]; then
  prepareProject
fi

if [[ "${behindNginx}" == "yes" ]]; then
  # A PHP-FPM of its own, which runs as the project user, passes on the variables and logs to the output of the service
  fpmConfigurationFile="/usr/local/etc/${serviceName}-fpm.conf"
  echo "Creating PHP-FPM configuration at: ${fpmConfigurationFile}"
  mkdir -p /usr/local/etc
  cat <<EOF > "${fpmConfigurationFile}"
[global]
error_log = /dev/null

[${serviceName}]
listen = 127.0.0.1:${fpmPort}
pm = dynamic
pm.max_children = 10
pm.start_servers = 2
pm.min_spare_servers = 1
pm.max_spare_servers = 3
clear_env = no
catch_workers_output = yes
decorate_workers_output = no
php_admin_flag[log_errors] = on
php_admin_flag[display_errors] = off
EOF

  nginxVersion=$(nginx -v 2>&1 | grep -oE '[0-9]+\.[0-9]+' | head -n 1)
  cosyses \
    --applicationName Nginx \
    --applicationVersion "${nginxVersion}" \
    --applicationScript vhost.sh \
    --serverName "${serviceName}" \
    --httpPort "${port}" \
    --webPath "${appPath}/${phpPublicPath}" \
    --webUser "${user}" \
    --webGroup "$(id -gn "${user}")" \
    --fpmHostName 127.0.0.1 \
    --fpmHostPort "${fpmPort}" \
    --sslTerminated yes \
    --forceSsl no \
    --defaultServer yes \
    --overwrite yes

  # --force-stderr: without it PHP-FPM opens its log file, which the project user may not do for the output of a service
  serviceCommand="exec $(command -v "php-fpm${phpVersion}") --nodaemonize --force-stderr --fpm-config $(printf '%q' "${fpmConfigurationFile}")"
elif [[ "${mode}" == "production" ]] && [[ "${ownServer}" == "yes" ]]; then
  serviceCommand=$(productionCommand)
else
  serviceCommand=$(developmentCommand)
fi

createService "${serviceCommand}" \
  --environmentFile "${envFile}" \
  --description "${serviceName} (${phpFramework})" \
  --writtenBy "cosyses ${phpFramework}"

if [[ "${behindNginx}" == "yes" ]]; then
  nginx -t
  if [[ -d /run/systemd/system ]]; then
    systemctl reload-or-restart nginx
  elif [[ "${start}" == "yes" ]]; then
    # Reloads a running Nginx, otherwise starts it
    nginx -s reload 2>/dev/null || nginx -c /etc/nginx/nginx.conf
  fi
elif [[ -f "/etc/nginx/conf.d/${serviceName}.conf" ]]; then
  # From an earlier installation in production mode, the development server needs the port
  rm -f "/etc/nginx/conf.d/${serviceName}.conf"
  if [[ -d /run/systemd/system ]]; then
    systemctl reload-or-restart nginx
  else
    nginx -s reload 2>/dev/null || true
  fi
fi
