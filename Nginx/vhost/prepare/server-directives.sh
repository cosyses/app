#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

Appends optional directives to the server block of a vhost that the calling vhost script has opened: the address of
the visitor from a header of a proxy in front (e.g. Cloudflare Tunnel), the largest request body and files of the
application's own directives. Options that are empty or "-" add nothing.

usage: ${scriptFileName} options

OPTIONS:
  --help               Show this message
  --serverName         Server name
  --realIpHeader       Header with the address of the visitor, e.g. CF-Connecting-IP or X-Forwarded-For (optional)
  --realIpFrom         Comma separated addresses or ranges of the proxies whose header is trusted,
                       default: 10.0.0.0/8,172.16.0.0/12,192.168.0.0/16 (private networks, as Docker uses)
  --clientMaxBodySize  Largest request body, e.g. 40m (optional)
  --includeFile        Comma separated files with further directives of the server block (optional)

Example: ${scriptFileName} --serverName www.example.com --realIpHeader CF-Connecting-IP --clientMaxBodySize 40m
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

serverName=
realIpHeader=
realIpFrom=
clientMaxBodySize=
includeFile=
source "${cosysesPath}/prepare-parameters.sh"

if [[ -z "${serverName}" ]]; then
  echo "No server name specified!"
  exit 1
fi

if [[ "${realIpHeader}" == "-" ]]; then
  realIpHeader=
fi

if [[ -z "${realIpFrom}" ]] || [[ "${realIpFrom}" == "-" ]]; then
  realIpFrom="10.0.0.0/8,172.16.0.0/12,192.168.0.0/16"
fi

if [[ "${clientMaxBodySize}" == "-" ]]; then
  clientMaxBodySize=
fi

if [[ "${includeFile}" == "-" ]]; then
  includeFile=
fi

configurationFile="/etc/nginx/conf.d/${serverName}.conf"

if [[ -n "${realIpHeader}" ]]; then
  IFS=',' read -r -a realIpFromList <<< "${realIpFrom}"
  for realIpFromEntry in "${realIpFromList[@]}"; do
    echo "  set_real_ip_from ${realIpFromEntry};" >> "${configurationFile}"
  done
  echo "  real_ip_header ${realIpHeader};" >> "${configurationFile}"
fi

if [[ -n "${clientMaxBodySize}" ]]; then
  echo "  client_max_body_size ${clientMaxBodySize};" >> "${configurationFile}"
fi

if [[ -n "${includeFile}" ]]; then
  IFS=',' read -r -a includeFileList <<< "${includeFile}"
  for includeFileEntry in "${includeFileList[@]}"; do
    echo "  include ${includeFileEntry};" >> "${configurationFile}"
  done
fi
