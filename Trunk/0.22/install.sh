#!/bin/bash -e

# Installs the statically linked release binary of Trunk, which builds and serves Rust applications for the browser
echo "Installing Trunk"
case "$(uname -m)" in
  x86_64) architecture="x86_64"; trunkChecksum="8c2ace46d7aac385096fee7e6905047a6b449b7917031f2b91e9a1caf437b827" ;;
  aarch64) architecture="aarch64"; trunkChecksum="019e6cf750622bdf6c3e56da1d0913ac63cf0a303a532aa46ad9d61c1b9252a0" ;;
  *)
    >&2 echo "Unsupported architecture: $(uname -m)"
    exit 1
    ;;
esac

trunkName="trunk-${architecture}-unknown-linux-musl.tar.gz"
trunkPath=$(mktemp -d)
wget -nv "https://github.com/trunk-rs/trunk/releases/download/v0.22.3/${trunkName}" -O "${trunkPath}/${trunkName}" 2>&1
echo "Verifying checksum of: ${trunkName}"
echo "${trunkChecksum}  ${trunkPath}/${trunkName}" | sha256sum --check --strict
tar -xzf "${trunkPath}/${trunkName}" -C "${trunkPath}"
install -m 0755 "$(find "${trunkPath}" -type f -name trunk)" /usr/local/bin/trunk
rm -rf "${trunkPath}"

trunk --version
