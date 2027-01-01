#!/bin/bash -e

# Installs the release binary of the Dioxus CLI (dx), which creates, builds and serves Dioxus applications. Its version is
# that of the newest Dioxus library, dx reports any other as incompatible. Not the statically linked binary: that one
# builds the server part of applications for musl, which needs rustup
echo "Installing Dioxus CLI"
case "$(uname -m)" in
  x86_64) architecture="x86_64"; dioxusChecksum="4363e4ed2a3f1eb7f4d38d2d59aed59ce43271c44c16b425e92c89a64761fbe7" ;;
  aarch64) architecture="aarch64"; dioxusChecksum="8f1a17d3218700ffbe15e6540d936a178b2556fc801121a31082e3ba4ab9ef55" ;;
  *)
    >&2 echo "Unsupported architecture: $(uname -m)"
    exit 1
    ;;
esac

dioxusName="dx-${architecture}-unknown-linux-gnu.tar.gz"
dioxusPath=$(mktemp -d)
wget -nv "https://github.com/DioxusLabs/dioxus/releases/download/v0.7.10/${dioxusName}" -O "${dioxusPath}/${dioxusName}" 2>&1
echo "Verifying checksum of: ${dioxusName}"
echo "${dioxusChecksum}  ${dioxusPath}/${dioxusName}" | sha256sum --check --strict
tar -xzf "${dioxusPath}/${dioxusName}" -C "${dioxusPath}"
install -m 0755 "$(find "${dioxusPath}" -type f -name dx)" /usr/local/bin/dx
rm -rf "${dioxusPath}"

dx --version
