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
  --help         Show this message
  --httpPort     HTTP port, default: 80
  --sslPort      SSL Port, default: 443
  --sslCertFile  SSL certificate file, default: /etc/ssl/certs/ssl-cert-snakeoil.pem
  --sslKeyFile   SSL key file, default: /etc/ssl/private/ssl-cert-snakeoil.key

Example: ${scriptFileName} --httpPort 80 --sslPort 443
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

# Set by the version specific install.sh which sources this script
if [[ -z "${nginxVersion}" ]]; then
  >&2 echo "No Nginx version specified!"
  echo ""
  exit 1
fi

if [[ "${nginxRepository}" != "mainline" ]] && [[ "${nginxRepository}" != "stable" ]]; then
  >&2 echo "No Nginx repository (mainline/stable) specified!"
  echo ""
  exit 1
fi

if [[ -z "${nginxPidFile}" ]]; then
  >&2 echo "No Nginx pid file specified!"
  echo ""
  exit 1
fi

httpPort=
sslPort=
sslCertFile=
sslKeyFile=
source "${cosysesPath}/prepare-parameters.sh"

if [[ -z "${httpPort}" ]]; then
  httpPort="80"
fi

if [[ -z "${sslPort}" ]]; then
  sslPort="443"
fi

if [[ -n "${sslCertFile}" ]] && [[ ! -f "${sslCertFile}" ]]; then
  echo "Invalid SSL certificate file specified!"
  exit 1
fi

if [[ -z "${sslCertFile}" ]]; then
  sslCertFile="/etc/ssl/certs/ssl-cert-snakeoil.pem"
fi

if [[ -n "${sslKeyFile}" ]] && [[ ! -f "${sslKeyFile}" ]]; then
  echo "Invalid SSL key file specified!"
  exit 1
fi

if [[ -z "${sslKeyFile}" ]]; then
  sslKeyFile="/etc/ssl/private/ssl-cert-snakeoil.key"
fi

install-package ssl-cert
add-certificate "default" "${sslCertFile}" "${sslKeyFile}"

# Debian (which uses this script as well) has no need for the old OpenSSL of Ubuntu
if [[ "${distribution}" != "Debian" ]]; then
  architecture=$(dpkg --print-architecture)
  if [[ "${architecture}" == "amd64" ]]; then
    install-package-from-deb libssl1.1 1.1.1f-1ubuntu2 http://archive.ubuntu.com/ubuntu/pool/main/o/openssl/libssl1.1_1.1.1f-1ubuntu2_amd64.deb
  elif [[ "${architecture}" == "arm64" ]]; then
    install-package-from-deb libssl1.1 1.1_1.1.1f-1ubuntu2 http://launchpadlibrarian.net/475575244/libssl1.1_1.1.1f-1ubuntu2_arm64.deb
  fi
fi

# The repositories of nginx.org for Ubuntu (noble) and Debian (bookworm, trixie)
if [[ "${distribution}" == "Debian" ]]; then
  nginxRepositoryOs="debian"
  nginxRepositoryCodename=$(awk -F= '/^VERSION_CODENAME=/{print $2}' /etc/os-release | tr -d '"')
else
  nginxRepositoryOs="ubuntu"
  nginxRepositoryCodename="noble"
fi

if [[ "${nginxRepository}" == "mainline" ]]; then
  add-gpg-repository "nginx.list" "http://nginx.org/packages/mainline/${nginxRepositoryOs}/" "${nginxRepositoryCodename}" "nginx" "http://nginx.org/keys/nginx_signing.key" "y"
else
  add-gpg-repository "nginx.list" "https://nginx.org/packages/${nginxRepositoryOs}/" "${nginxRepositoryCodename}" "nginx" "https://nginx.org/keys/nginx_signing.key" "y"
fi
install-package nginx "${nginxVersion}"

add-file-content-before /etc/security/limits.conf "nginx       soft    nofile  32768" "# End of file" 1
add-file-content-before /etc/security/limits.conf "nginx       hard    nofile  65536" "# End of file" 1
# Debian 13 has no /etc/sysctl.conf
if [[ -f /etc/sysctl.conf ]]; then
  sysctl -p
fi

service nginx stop

rm -rf /var/log/nginx/*

replace-file-content /etc/nginx/nginx.conf "nginx-access.log" "access.log"
replace-file-content /etc/nginx/nginx.conf "nginx-error.log" "error.log"
replace-file-content /etc/nginx/nginx.conf "sendfile off" "sendfile on"
replace-file-content /etc/nginx/nginx.conf "worker_connections  32768;" "worker_connections  1024;"
add-file-content-after /etc/nginx/nginx.conf "worker_rlimit_nofile 32768;" "pid        ${nginxPidFile};" 1

usermod -a -G www-data nginx

if [[ ! -d /run/systemd/system ]]; then
  echo "Creating start script at: /usr/local/bin/nginx.sh"
  cat <<EOF > /usr/local/bin/nginx.sh
#!/usr/bin/env bash
trap stop SIGTERM SIGINT SIGQUIT SIGHUP ERR
stop() {
  echo "Stopping Nginx"
  /usr/sbin/nginx -s quit
  exit
}
for command in "\$@"; do
  echo "Run: \${command}"
  /bin/bash "\${command}"
done
echo "Starting Nginx"
/usr/sbin/nginx -c /etc/nginx/nginx.conf &
tail -f /dev/null & wait \$!
EOF
  chmod +x /usr/local/bin/nginx.sh

  if [[ -d /usr/local/lib/start/ ]]; then
    echo "Creating start script at: /usr/local/lib/start/10-nginx.sh"
    cat <<EOF > /usr/local/lib/start/10-nginx.sh
#!/usr/bin/env bash
echo "Starting Nginx"
/usr/sbin/nginx -c /etc/nginx/nginx.conf
EOF
    chmod +x /usr/local/lib/start/10-nginx.sh
  fi

  if [[ -d /usr/local/lib/stop/ ]]; then
    echo "Creating stop script at: /usr/local/lib/stop/10-nginx.sh"
    cat <<EOF > /usr/local/lib/stop/10-nginx.sh
#!/usr/bin/env bash
echo "Stopping Nginx"
/usr/sbin/nginx -s quit
EOF
    chmod +x /usr/local/lib/stop/10-nginx.sh
  fi
else
  service nginx start
fi

cosyses \
  --applicationName "${applicationName}" \
  --applicationVersion "${applicationVersion}" \
  --applicationScript default.sh \
  --httpPort "${httpPort}" \
  --sslPort "${sslPort}" \
  --sslCertFile "${sslCertFile}" \
  --sslKeyFile "${sslKeyFile}"
