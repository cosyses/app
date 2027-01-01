#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOT

usage: ${scriptFileName} options

Installs Nuclei, which checks websites and servers for known security holes and careless settings, from the archive of
the GitHub release. The checks (nuclei-templates) are not included: nuclei -update-templates downloads them.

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
if [[ -z "${nucleiVersion}" ]] || [[ -z "${nucleiChecksumAmd64}" ]] || [[ -z "${nucleiChecksumArm64}" ]]; then
  >&2 echo "No Nuclei version and checksums specified!"
  echo ""
  exit 1
fi

source "${cosysesPath}/prepare-parameters.sh"

case "$(dpkg --print-architecture)" in
  amd64) nucleiArchitecture="amd64"; nucleiChecksum="${nucleiChecksumAmd64}";;
  arm64) nucleiArchitecture="arm64"; nucleiChecksum="${nucleiChecksumArm64}";;
  *) >&2 echo "Unsupported architecture: $(dpkg --print-architecture)"; exit 1;;
esac

install-package ca-certificates
install-package unzip
install-package wget

nucleiArchiveName="nuclei_${nucleiVersion}_linux_${nucleiArchitecture}.zip"
nucleiDownloadUrl="https://github.com/projectdiscovery/nuclei/releases/download/v${nucleiVersion}/${nucleiArchiveName}"
nucleiDownloadPath=$(mktemp -d)

echo "Downloading Nuclei ${nucleiVersion} from: ${nucleiDownloadUrl}"
wget -nv "${nucleiDownloadUrl}" -O "${nucleiDownloadPath}/${nucleiArchiveName}" 2>&1

echo "Verifying checksum of: ${nucleiArchiveName}"
echo "${nucleiChecksum}  ${nucleiDownloadPath}/${nucleiArchiveName}" | sha256sum --check --strict

unzip -q "${nucleiDownloadPath}/${nucleiArchiveName}" nuclei -d "${nucleiDownloadPath}"
install -m 0755 "${nucleiDownloadPath}/nuclei" /usr/local/bin/nuclei
rm -rf "${nucleiDownloadPath}"

nuclei -version -disable-update-check
