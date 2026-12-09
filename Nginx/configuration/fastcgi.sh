#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

Sets how long Nginx waits for an answer of PHP FPM (or any FastCGI server) for every server block, in the http block of
nginx.conf (the default is 60s). A server or location setting its own value keeps it.

usage: ${scriptFileName} options

OPTIONS:
  --help         Show this message
  --readTimeout  Time to wait for the answer, e.g. 100s

Example: ${scriptFileName} --readTimeout 100s
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  usage
  exit 1
fi

readTimeout=
source "${cosysesPath}/prepare-parameters.sh"

if [[ -z "${readTimeout}" ]]; then
  >&2 echo "No read timeout specified!"
  usage
  exit 1
fi

add-file-content-before /etc/nginx/nginx.conf "    fastcgi_read_timeout ${readTimeout};" "    include /etc/nginx/conf.d/*.conf;" 1

# systemd when it runs (a server), otherwise reload a running Nginx (a container; a docker build has none)
if [[ -d /run/systemd/system ]]; then
  echo "Restarting Nginx"
  service nginx restart
elif pgrep -x nginx >/dev/null; then
  echo "Reloading Nginx"
  nginx -s reload
fi
