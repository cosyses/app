#!/bin/bash -e

# Installs the statically linked release binary of cargo-leptos, which builds the server and the browser part of Leptos
# applications
echo "Installing cargo-leptos"
case "$(uname -m)" in
  x86_64) architecture="x86_64"; cargoLeptosChecksum="6e8491db0b740068368cffe06c7e0eac58aa2c7fafff28f2736087b60336affa" ;;
  aarch64) architecture="aarch64"; cargoLeptosChecksum="fb84ba5bc2cfa918beb46bf6bc39d328b7fe183d3a74fccf93028534c01ca4ce" ;;
  *)
    >&2 echo "Unsupported architecture: $(uname -m)"
    exit 1
    ;;
esac

cargoLeptosName="cargo-leptos-${architecture}-unknown-linux-musl.tar.gz"
cargoLeptosPath=$(mktemp -d)
wget -nv "https://github.com/leptos-rs/cargo-leptos/releases/download/v0.3.14/${cargoLeptosName}" \
  -O "${cargoLeptosPath}/${cargoLeptosName}" 2>&1
echo "Verifying checksum of: ${cargoLeptosName}"
echo "${cargoLeptosChecksum}  ${cargoLeptosPath}/${cargoLeptosName}" | sha256sum --check --strict
tar -xzf "${cargoLeptosPath}/${cargoLeptosName}" -C "${cargoLeptosPath}"
install -m 0755 "$(find "${cargoLeptosPath}" -type f -name cargo-leptos)" /usr/local/bin/cargo-leptos
rm -rf "${cargoLeptosPath}"

cargo-leptos --version
