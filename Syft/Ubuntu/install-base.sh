#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOT

usage: ${scriptFileName} options

Installs Syft, which lists the software in container images and directories (SBOM), from the archive of the GitHub
release.

OPTIONS:
  --help  Show this message

Example: ${scriptFileName}
EOT
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

# Set by the version specific install.sh which sources this script
if [[ -z "${syftVersion}" ]] || [[ -z "${syftChecksumAmd64}" ]] || [[ -z "${syftChecksumArm64}" ]]; then
  >&2 echo "No Syft version and checksums specified!"
  echo ""
  exit 1
fi

source "${cosysesPath}/prepare-parameters.sh"

case "$(dpkg --print-architecture)" in
  amd64) syftArchitecture="amd64"; syftChecksum="${syftChecksumAmd64}";;
  arm64) syftArchitecture="arm64"; syftChecksum="${syftChecksumArm64}";;
  *) >&2 echo "Unsupported architecture: $(dpkg --print-architecture)"; exit 1;;
esac

install-package ca-certificates
install-package wget

syftArchiveName="syft_${syftVersion}_linux_${syftArchitecture}.tar.gz"
syftDownloadUrl="https://github.com/anchore/syft/releases/download/v${syftVersion}/${syftArchiveName}"
syftDownloadPath=$(mktemp -d)

echo "Downloading Syft ${syftVersion} from: ${syftDownloadUrl}"
wget -nv "${syftDownloadUrl}" -O "${syftDownloadPath}/${syftArchiveName}" 2>&1

echo "Verifying checksum of: ${syftArchiveName}"
echo "${syftChecksum}  ${syftDownloadPath}/${syftArchiveName}" | sha256sum --check --strict

tar -xzf "${syftDownloadPath}/${syftArchiveName}" -C "${syftDownloadPath}" --no-same-owner syft
install -m 0755 "${syftDownloadPath}/syft" /usr/local/bin/syft
rm -rf "${syftDownloadPath}"

syft version
