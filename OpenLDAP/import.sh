#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Adds the entries of an LDIF file to the running OpenLDAP server on this machine. Entries that exist already are left
as they are.

OPTIONS:
  --help           Show this message
  --ldifFile       Path of the LDIF file
  --domain         Domain of the directory, default: example.com
  --adminPassword  Password of the administrator (cn=admin,<base DN>)
  --port           Port, default: 389

Example: ${scriptFileName} --ldifFile /var/www/app/ldap/users.ldif --domain example.com --adminPassword secret
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

ldifFile=
domain=
adminPassword=
port=
source "${cosysesPath}/prepare-parameters.sh"

if [[ -z "${ldifFile}" ]]; then
  >&2 echo "No LDIF file specified!"
  usage
  exit 1
fi

if [[ ! -f "${ldifFile}" ]]; then
  >&2 echo "LDIF file not found: ${ldifFile}"
  exit 1
fi

if [[ -z "${domain}" ]]; then
  domain="example.com"
fi

if [[ -z "${adminPassword}" ]]; then
  >&2 echo "No administrator password specified!"
  usage
  exit 1
fi

if [[ -z "${port}" ]]; then
  port="389"
fi

baseDn="dc=${domain//./,dc=}"

echo "Adding the entries of: ${ldifFile} to: ${baseDn}"
result=0
output=$(ldapadd -c -x -H "ldap://127.0.0.1:${port}" -D "cn=admin,${baseDn}" -w "${adminPassword}" -f "${ldifFile}" 2>&1) || result=$?
echo "${output}"

# With -c the exit code only tells the last error, so every error is checked; 68: an entry exists already
if [[ "${result}" != 0 ]]; then
  if [[ "${result}" != 68 ]] || grep -E "^ldap_add: " <<< "${output}" | grep -qv "(68)"; then
    >&2 echo "Could not add all entries (LDAP error ${result})"
    exit 1
  fi
fi
