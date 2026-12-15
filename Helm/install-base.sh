#!/bin/bash -e

# Installs the official Helm release binary (amd64, arm64), checked against its SHA-256, to /usr/local/bin.
# Distribution-independent (needs curl, tar, sha256sum). Set by the version's wrapper: helmVersion (the full release,
# e.g. 4.3.3), helmChecksumAmd64, helmChecksumArm64.

if [[ -z "${helmVersion}" ]] || [[ -z "${helmChecksumAmd64}" ]] || [[ -z "${helmChecksumArm64}" ]]; then
  >&2 echo "No Helm version and checksums set!"
  exit 1
fi

case "$(uname -m)" in
  x86_64) helmPlatform="linux-amd64"; helmChecksum="${helmChecksumAmd64}" ;;
  aarch64) helmPlatform="linux-arm64"; helmChecksum="${helmChecksumArm64}" ;;
  *)
    >&2 echo "Unsupported architecture: $(uname -m)"
    exit 1
    ;;
esac

helmDownloadPath=$(mktemp -d)
helmArchive="helm-v${helmVersion}-${helmPlatform}.tar.gz"
echo "Downloading Helm ${helmVersion}"
curl -Lsf "https://get.helm.sh/${helmArchive}" -o "${helmDownloadPath}/${helmArchive}"
echo "Verifying checksum of: ${helmArchive}"
echo "${helmChecksum}  ${helmDownloadPath}/${helmArchive}" | sha256sum --check --strict
tar -C "${helmDownloadPath}" --strip-components=1 -xzf "${helmDownloadPath}/${helmArchive}"
install -m 0755 "${helmDownloadPath}/helm" /usr/local/bin/helm
rm -rf "${helmDownloadPath}"

helm version
