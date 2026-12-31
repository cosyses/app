#!/bin/bash -e

# Installs the standalone program of Tailwind CSS (its command line client with everything it needs, no Node.js), the
# same version on every distribution: the glibc build, or the musl build on Alpine
echo "Installing Tailwind CSS"
libraryVariant=""
if [[ -f /etc/alpine-release ]]; then
  libraryVariant="-musl"
  # The musl build is linked against the C++ runtime
  install-package libstdc++
fi

case "$(uname -m)${libraryVariant}" in
  x86_64) architecture="x64"; tailwindcssChecksum="e47695cee3f0d90623a91f3939b08bdee610eb5ad99340adff9d4145b284d6cc" ;;
  aarch64) architecture="arm64"; tailwindcssChecksum="ffcd0d21dbd7c605dc12743ff0c0b47debc963c86b399674084c1c8f2c96ecad" ;;
  x86_64-musl) architecture="x64-musl"; tailwindcssChecksum="bb050edd13f15006d872a9bb1772b908618a8df6806d30bf095cba26a09e640b" ;;
  aarch64-musl) architecture="arm64-musl"; tailwindcssChecksum="564dad3028c029b0c69042c66a7a79873ed7289b73fcb7b37973fbf79cb9a32f" ;;
  *)
    >&2 echo "Unsupported architecture: $(uname -m)"
    exit 1
    ;;
esac

tailwindcssName="tailwindcss-linux-${architecture}"
tailwindcssPath=$(mktemp -d)
wget -nv "https://github.com/tailwindlabs/tailwindcss/releases/download/v4.3.5/${tailwindcssName}" \
  -O "${tailwindcssPath}/${tailwindcssName}" 2>&1
echo "Verifying checksum of: ${tailwindcssName}"
echo "${tailwindcssChecksum}  ${tailwindcssPath}/${tailwindcssName}" | sha256sum --check --strict
install -m 0755 "${tailwindcssPath}/${tailwindcssName}" /usr/local/bin/tailwindcss
rm -rf "${tailwindcssPath}"

# There is no --version option, the help begins with the version
tailwindcss --help | head -n 1
