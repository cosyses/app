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

# Installs the release archive of the Profilement CLI, a static binary, on every distribution
echo "Installing Profilement CLI"
case "$(uname -m)" in
  x86_64) architecture="amd64"; profilementChecksum="bdca29f0812f8454b7ec9e10a4e428dd6900ee0825b16e42ed4d99f0cca09bed" ;;
  aarch64) architecture="arm64"; profilementChecksum="07f0bc15bd27ed2f6183c8b5603d6c682e2ff32ae4255d2d84aec5760ba71cb1" ;;
  *)
    >&2 echo "Unsupported architecture: $(uname -m)"
    exit 1
    ;;
esac

profilementName="profilement-1.1.49-linux-${architecture}"
profilementPath=$(mktemp -d)
wget -nv "https://github.com/profilement-app/cli/releases/download/1.1.49/${profilementName}.tar.gz" -O "${profilementPath}/${profilementName}.tar.gz" 2>&1
echo "Verifying checksum of: ${profilementName}.tar.gz"
echo "${profilementChecksum}  ${profilementPath}/${profilementName}.tar.gz" | sha256sum --check --strict
tar -xzf "${profilementPath}/${profilementName}.tar.gz" -C "${profilementPath}"
install -m 0755 "${profilementPath}/profilement" /usr/local/bin/profilement
rm -rf "${profilementPath}"

profilement version
