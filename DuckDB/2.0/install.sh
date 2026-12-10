#!/bin/bash -e

# Installs the release binary of the DuckDB command line client (reads Parquet, CSV and JSON files with SQL), the same
# version on every distribution: the glibc build, or the musl build on Alpine
echo "Installing DuckDB"
libraryVariant=""
if [[ -f /etc/alpine-release ]]; then
  libraryVariant="-musl"
fi

case "$(uname -m)${libraryVariant}" in
  x86_64) architecture="amd64"; duckdbChecksum="b676268be4d39e4e41a904442c9796c9914e645cc085c7505f048f2c992b5eca" ;;
  aarch64) architecture="arm64"; duckdbChecksum="84e37891fcc45c887e30220f51a4914995cd8174139e87f8efd311ac83c956a7" ;;
  x86_64-musl) architecture="amd64-musl"; duckdbChecksum="a4b71ca703c143b1ee198a1d2d4c49778fc6660157098782acb94973a3ebcea1" ;;
  aarch64-musl) architecture="arm64-musl"; duckdbChecksum="70b9c629688ba8a76e15021b4b9e2ee5687e04d835d2d2f14367ea698bcca913" ;;
  *)
    >&2 echo "Unsupported architecture: $(uname -m)"
    exit 1
    ;;
esac

duckdbArchive="duckdb-cli-linux-${architecture}.tar.gz"
duckdbPath=$(mktemp -d)
wget -nv "https://github.com/duckdb/duckdb/releases/download/v2.0.1/${duckdbArchive}" -O "${duckdbPath}/${duckdbArchive}" 2>&1
echo "Verifying checksum of: ${duckdbArchive}"
echo "${duckdbChecksum}  ${duckdbPath}/${duckdbArchive}" | sha256sum --check --strict
tar -xzf "${duckdbPath}/${duckdbArchive}" -C "${duckdbPath}"
install -m 0755 "${duckdbPath}/duckdb" /usr/local/bin/duckdb
rm -rf "${duckdbPath}"

duckdb --version
