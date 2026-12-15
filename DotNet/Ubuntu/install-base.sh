#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Installs the .NET SDK (with the .NET and ASP.NET Core runtimes it contains) from the binary archives of Microsoft to
/usr/share/dotnet and links /usr/local/bin/dotnet. The archive is checked against the SHA-512 hash of the release
metadata. Several SDK versions can be installed side by side, the dotnet command picks the one a project asks for in its
global.json (or the newest).

OPTIONS:
  --help        Show this message
  --sdkVersion  The SDK version to install, default: the version of this routine (see: cosyses list DotNet)

Example: ${scriptFileName}
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

# Set by the version specific install.sh which sources this script
if [[ -z "${dotnetChannel}" ]]; then
  >&2 echo "No .NET channel specified!"
  echo ""
  exit 1
fi

if [[ -z "${dotnetSdkVersion}" ]]; then
  >&2 echo "No .NET SDK version specified!"
  echo ""
  exit 1
fi

sdkVersion=
source "${cosysesPath}/prepare-parameters.sh"

if [[ -z "${sdkVersion}" ]]; then
  sdkVersion="${dotnetSdkVersion}"
fi

if [[ "${sdkVersion}" != "${dotnetChannel}."* ]]; then
  >&2 echo "SDK version: ${sdkVersion} does not belong to .NET ${dotnetChannel}"
  exit 1
fi

architecture=$(uname -m)
if [[ "${architecture}" == "x86_64" ]]; then
  rid="linux-x64"
elif [[ "${architecture}" == "aarch64" ]]; then
  rid="linux-arm64"
else
  >&2 echo "Unsupported architecture: ${architecture}"
  exit 1
fi

export DEBIAN_FRONTEND=noninteractive

install-package ca-certificates
install-package jq
install-package libgssapi-krb5-2
install-package zlib1g
install-package libstdc++6

# The package names of ICU and OpenSSL carry their version, which differs per release
icuPackage=$(apt-cache pkgnames libicu | grep -E '^libicu[0-9]+$' | sort -V | tail -n 1)
if [[ -z "${icuPackage}" ]]; then
  >&2 echo "No ICU package found"
  exit 1
fi
install-package "${icuPackage}"

for sslPackage in libssl3t64 libssl3 libssl1.1; do
  if apt-cache pkgnames "${sslPackage}" | grep -qx "${sslPackage}"; then
    install-package "${sslPackage}"
    break
  fi
done

dotnetPath="/usr/share/dotnet"

if [[ -d "${dotnetPath}/sdk/${sdkVersion}" ]]; then
  echo ".NET SDK ${sdkVersion} already installed"
else
  metadataUrl="https://builds.dotnet.microsoft.com/dotnet/release-metadata/${dotnetChannel}/releases.json"
  echo "Downloading release metadata from: ${metadataUrl}"
  metadata=$(wget -q -O - "${metadataUrl}")

  file=$(echo "${metadata}" | jq -r --arg version "${sdkVersion}" --arg rid "${rid}" \
    '[.releases[] | (.sdks // [.sdk])[] | select(.version == $version) | .files[] | select(.rid == $rid and (.name | endswith(".tar.gz")))][0] | select(. != null) | "\(.url) \(.hash)"')
  if [[ -z "${file}" ]]; then
    >&2 echo "No archive of .NET SDK ${sdkVersion} for ${rid} found in: ${metadataUrl}"
    exit 1
  fi
  downloadUrl="${file%% *}"
  hash="${file##* }"

  mkdir -p /tmp/dotnet
  echo "Downloading .NET SDK ${sdkVersion} from: ${downloadUrl}"
  wget -nv -O /tmp/dotnet/dotnet-sdk.tar.gz "${downloadUrl}"
  echo "${hash}  /tmp/dotnet/dotnet-sdk.tar.gz" | sha512sum -c -

  echo "Extracting to: ${dotnetPath}"
  mkdir -p "${dotnetPath}"
  tar -xzf /tmp/dotnet/dotnet-sdk.tar.gz -C "${dotnetPath}"
  rm -rf /tmp/dotnet
fi

ln -sf "${dotnetPath}/dotnet" /usr/local/bin/dotnet

echo "Writing environment to: /etc/profile.d/dotnet.sh"
cat <<EOF > /etc/profile.d/dotnet.sh
export DOTNET_ROOT=${dotnetPath}
export DOTNET_CLI_TELEMETRY_OPTOUT=1
export DOTNET_NOLOGO=1
if [[ -n "\${HOME}" ]] && [[ ":\${PATH}:" != *":\${HOME}/.dotnet/tools:"* ]]; then
  export PATH="\${PATH}:\${HOME}/.dotnet/tools"
fi
EOF
chmod 0644 /etc/profile.d/dotnet.sh

# Non-login shells (docker exec, ads bash) read /etc/bash.bashrc instead of /etc/profile
if [[ -f /etc/bash.bashrc ]] && ! grep -q "/etc/profile.d/dotnet.sh" /etc/bash.bashrc; then
  echo "[[ -f /etc/profile.d/dotnet.sh ]] && source /etc/profile.d/dotnet.sh" >> /etc/bash.bashrc
fi

DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1 dotnet --list-sdks
