#!/bin/bash -e

# Installs the release binary of the Dioxus CLI (dx), which creates, builds and serves applications with Dioxus 0.6, dx
# reports any other version as incompatible
echo "Installing Dioxus CLI"
if [[ "$(uname -m)" != "x86_64" ]]; then
  >&2 echo "Unsupported architecture: $(uname -m), version 0.6 was only released for x86_64"
  exit 1
fi

dioxusName="dx-x86_64-unknown-linux-gnu-v0.6.3.tar.gz"
dioxusChecksum="2d2e205bad9715141019ec558e19874d3922c7803656e98ba4518c18a0e22196"
dioxusPath=$(mktemp -d)
wget -nv "https://github.com/DioxusLabs/dioxus/releases/download/v0.6.3/${dioxusName}" -O "${dioxusPath}/${dioxusName}" 2>&1
echo "Verifying checksum of: ${dioxusName}"
echo "${dioxusChecksum}  ${dioxusPath}/${dioxusName}" | sha256sum --check --strict
tar -xzf "${dioxusPath}/${dioxusName}" -C "${dioxusPath}"
install -m 0755 "${dioxusPath}/dx" /usr/local/bin/dx
rm -rf "${dioxusPath}"

dx --version
