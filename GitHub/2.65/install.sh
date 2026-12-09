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

# Installs the release archive of the GitHub CLI, the same version on every distribution: the apt repository of GitHub
# only keeps the latest version, so a fixed version can not be installed from it
echo "Installing GitHub CLI"
case "$(uname -m)" in
  x86_64) architecture="amd64"; ghChecksum="762569efe785082b7d1feb06995efece1a9cecce16da8503ac6fdbcbea04085b" ;;
  aarch64) architecture="arm64"; ghChecksum="8bcec9f3ee5c7c3700359a75da774c71221064a0ba017537795aa32ac8bbb481" ;;
  *)
    >&2 echo "Unsupported architecture: $(uname -m)"
    exit 1
    ;;
esac

ghName="gh_2.65.0_linux_${architecture}"
ghPath=$(mktemp -d)
wget -nv "https://github.com/cli/cli/releases/download/v2.65.0/${ghName}.tar.gz" -O "${ghPath}/${ghName}.tar.gz" 2>&1
echo "Verifying checksum of: ${ghName}.tar.gz"
echo "${ghChecksum}  ${ghPath}/${ghName}.tar.gz" | sha256sum --check --strict
tar -xzf "${ghPath}/${ghName}.tar.gz" -C "${ghPath}"
install -m 0755 "${ghPath}/${ghName}/bin/gh" /usr/local/bin/gh
rm -rf "${ghPath}"

gh --version
