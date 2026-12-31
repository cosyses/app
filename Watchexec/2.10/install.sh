#!/bin/bash -e

# Installs the statically linked release binary of Watchexec, which runs a command again when files change
echo "Installing Watchexec"
case "$(uname -m)" in
  x86_64) architecture="x86_64"; watchexecChecksum="95e205632a14ba97ed60b5de5079c1ff7234d902c5da8e9e64455d08b7490764" ;;
  aarch64) architecture="aarch64"; watchexecChecksum="ccf74e143802bb4a173d2c2a0b47e8ea1acea6759639c7f76c0fd0424099b0f7" ;;
  *)
    >&2 echo "Unsupported architecture: $(uname -m)"
    exit 1
    ;;
esac

if [[ ! -x "$(command -v xz)" ]]; then
  if [[ -x "$(command -v apt-get)" ]]; then
    install-package xz-utils
  else
    install-package xz
  fi
fi

watchexecName="watchexec-2.10.0-${architecture}-unknown-linux-musl"
watchexecPath=$(mktemp -d)
wget -nv "https://github.com/watchexec/watchexec/releases/download/v2.10.0/${watchexecName}.tar.xz" \
  -O "${watchexecPath}/${watchexecName}.tar.xz" 2>&1
echo "Verifying checksum of: ${watchexecName}.tar.xz"
echo "${watchexecChecksum}  ${watchexecPath}/${watchexecName}.tar.xz" | sha256sum --check --strict
tar -xJf "${watchexecPath}/${watchexecName}.tar.xz" -C "${watchexecPath}"
install -m 0755 "${watchexecPath}/${watchexecName}/watchexec" /usr/local/bin/watchexec
rm -rf "${watchexecPath}"

watchexec --version
