#!/bin/bash -e

# Installs the statically linked release binary of the Dioxus CLI (dx), which creates, builds and serves Dioxus
# applications
echo "Installing Dioxus CLI"
case "$(uname -m)" in
  x86_64) architecture="x86_64"; dioxusChecksum="a0f51fb50f6bd5d9238906fb2614268ad42c5a576bab62baecc92e2f1821f566" ;;
  aarch64) architecture="aarch64"; dioxusChecksum="f361fa7452e3411f2af114e61d2ff2ce21bd5488c8e242b2e103f675b9394fa2" ;;
  *)
    >&2 echo "Unsupported architecture: $(uname -m)"
    exit 1
    ;;
esac

dioxusName="dx-${architecture}-unknown-linux-musl.tar.gz"
dioxusPath=$(mktemp -d)
wget -nv "https://github.com/DioxusLabs/dioxus/releases/download/v0.7.12/${dioxusName}" -O "${dioxusPath}/${dioxusName}" 2>&1
echo "Verifying checksum of: ${dioxusName}"
echo "${dioxusChecksum}  ${dioxusPath}/${dioxusName}" | sha256sum --check --strict
tar -xzf "${dioxusPath}/${dioxusName}" -C "${dioxusPath}"
install -m 0755 "$(find "${dioxusPath}" -type f -name dx)" /usr/local/bin/dx
rm -rf "${dioxusPath}"

dx --version
