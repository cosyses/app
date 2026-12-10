#!/bin/bash -e

# Installs the official Rust standalone installer for the machine's architecture (x86_64, aarch64), checked against
# its SHA-256, to /usr/local (rustc, cargo, rustfmt, clippy and the standard library; no local documentation), and
# gcc as the linker Rust needs. Set by the version's wrapper: rustVersion (the full release, e.g. 1.100.1),
# rustChecksumAmd64, rustChecksumArm64.

if [[ -z "${rustVersion}" ]] || [[ -z "${rustChecksumAmd64}" ]] || [[ -z "${rustChecksumArm64}" ]]; then
  >&2 echo "No Rust version and checksums set!"
  exit 1
fi

install-package ca-certificates
install-package curl
install-package xz-utils
install-package gcc
install-package libc6-dev

if [[ -x /usr/local/bin/rustc ]] && [[ "$(/usr/local/bin/rustc --version | cut -d' ' -f2)" == "${rustVersion}" ]]; then
  echo "Rust ${rustVersion} already installed"
else
  case "$(uname -m)" in
    x86_64) rustTarget="x86_64-unknown-linux-gnu"; rustChecksum="${rustChecksumAmd64}" ;;
    aarch64) rustTarget="aarch64-unknown-linux-gnu"; rustChecksum="${rustChecksumArm64}" ;;
    *)
      >&2 echo "Unsupported architecture: $(uname -m)"
      exit 1
      ;;
  esac

  rustName="rust-${rustVersion}-${rustTarget}"
  rustDirectory=$(mktemp -d)
  echo "Downloading Rust ${rustVersion} for ${rustTarget}"
  curl -Lsf "https://static.rust-lang.org/dist/${rustName}.tar.xz" -o "${rustDirectory}/${rustName}.tar.xz"
  echo "Verifying checksum of: ${rustName}.tar.xz"
  echo "${rustChecksum}  ${rustDirectory}/${rustName}.tar.xz" | sha256sum --check --strict

  if [[ -x /usr/local/lib/rustlib/uninstall.sh ]]; then
    echo "Removing the installed Rust"
    /usr/local/lib/rustlib/uninstall.sh
  fi

  echo "Installing Rust ${rustVersion}"
  tar -C "${rustDirectory}" -xJf "${rustDirectory}/${rustName}.tar.xz"
  "${rustDirectory}/${rustName}/install.sh" --prefix=/usr/local --without=rust-docs,rust-docs-json-preview
  rm -rf "${rustDirectory}"
fi

rustc --version
cargo --version
