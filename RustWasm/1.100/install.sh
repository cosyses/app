#!/bin/bash -e

# Adds the standard library for WebAssembly (wasm32-unknown-unknown) to the Rust of cosyses Rust 1.100, which needs
# exactly the same version
rustVersion="1.100.1"
rustWasmChecksum="8021de8ffd8f11cd1f745fc9ea3cb3f48f6f4de453684aea7fd6e6d75c37a1f1"
rustWasmName="rust-std-${rustVersion}-wasm32-unknown-unknown"

installedVersion=$(/usr/local/bin/rustc --version 2>/dev/null | cut -d ' ' -f 2 || true)
if [[ "${installedVersion}" != "${rustVersion}" ]]; then
  >&2 echo "Rust ${rustVersion} is needed in /usr/local, found: ${installedVersion:-none}. Install it first (cosyses Rust 1.100)"
  exit 1
fi

if [[ -d /usr/local/lib/rustlib/wasm32-unknown-unknown ]]; then
  echo "WebAssembly library of Rust ${rustVersion} already installed"
else
  if [[ ! -x "$(command -v xz)" ]]; then
    install-package xz-utils
  fi
  rustWasmPath=$(mktemp -d)
  echo "Downloading WebAssembly library of Rust ${rustVersion}"
  wget -nv "https://static.rust-lang.org/dist/${rustWasmName}.tar.xz" -O "${rustWasmPath}/${rustWasmName}.tar.xz" 2>&1
  echo "Verifying checksum of: ${rustWasmName}.tar.xz"
  echo "${rustWasmChecksum}  ${rustWasmPath}/${rustWasmName}.tar.xz" | sha256sum --check --strict
  tar -xJf "${rustWasmPath}/${rustWasmName}.tar.xz" -C "${rustWasmPath}"
  "${rustWasmPath}/${rustWasmName}/install.sh" --prefix=/usr/local
  rm -rf "${rustWasmPath}"
fi

rustc --print target-libdir --target wasm32-unknown-unknown
