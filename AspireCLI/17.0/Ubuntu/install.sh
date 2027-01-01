#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Installs the command line tool of Aspire (aspire) from its NuGet package to /usr/local/lib/aspire and links
/usr/local/bin/aspire. Aspire needs it to build and run an AppHost. The .NET SDK has to be installed
(cosyses DotNet 10.0).

On its first start the tool extracts the dashboard and the orchestrator it contains (about 380 MB) to .aspire in the
home of the user who runs it. It sends usage data to Microsoft unless ASPIRE_CLI_TELEMETRY_OPTOUT=true is set, which
this routine does for login shells.

OPTIONS:
  --help  Show this message

Example: ${scriptFileName}
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

source "${cosysesPath}/prepare-parameters.sh"

if ! dotnet --list-sdks 2>/dev/null | grep -qE "^[1-9][0-9]\."; then
  >&2 echo "The Aspire CLI needs the .NET SDK 10.0 or newer, install it first (cosyses DotNet 10.0)"
  exit 1
fi

export DOTNET_CLI_TELEMETRY_OPTOUT=1
export DOTNET_NOLOGO=1
export ASPIRE_CLI_TELEMETRY_OPTOUT=true

tmpPath=$(mktemp -d)
trap 'rm -rf "${tmpPath}"' EXIT

echo "Installing NuGet package: Aspire.Cli"
dotnet tool install Aspire.Cli --tool-path "${tmpPath}" --version "17.0.*"

# The package has the program of this architecture only. Out of the directory of a .NET tool, because there it extracts
# its files next to itself, which only root may do
program=$(find "${tmpPath}/.store" -type f -name aspire | head -n 1)
if [[ -z "${program}" ]]; then
  >&2 echo "No program found in the package Aspire.Cli"
  exit 1
fi
mkdir -p /usr/local/lib/aspire/bin
install -m 0755 "${program}" /usr/local/lib/aspire/bin/aspire
ln -sf /usr/local/lib/aspire/bin/aspire /usr/local/bin/aspire

echo "export ASPIRE_CLI_TELEMETRY_OPTOUT=true" > /etc/profile.d/aspire.sh
chmod 0644 /etc/profile.d/aspire.sh

aspire --version
