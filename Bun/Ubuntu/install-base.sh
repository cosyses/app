#!/bin/bash -e

# Installs the official Bun binary for the machine's architecture (amd64, arm64), checked against its SHA-256, to
# /usr/local/bin and links bunx. Processors without AVX2 get the baseline build, the regular one crashes there.
# Set by the version's wrapper: bunVersion (the full release, e.g. 1.5.0), bunChecksumAmd64, bunChecksumAmd64Baseline,
# bunChecksumArm64.

if [[ -z "${bunVersion}" ]] || [[ -z "${bunChecksumAmd64}" ]] || [[ -z "${bunChecksumAmd64Baseline}" ]] || [[ -z "${bunChecksumArm64}" ]]; then
  >&2 echo "No Bun version and checksums set!"
  exit 1
fi

if [[ -x /usr/local/bin/bun ]] && [[ "$(/usr/local/bin/bun --version)" == "${bunVersion}" ]]; then
  echo "Bun ${bunVersion} already installed"
else
  case "$(uname -m)" in
    x86_64)
      if grep -qw avx2 /proc/cpuinfo; then
        bunName="bun-linux-x64"
        bunChecksum="${bunChecksumAmd64}"
      else
        bunName="bun-linux-x64-baseline"
        bunChecksum="${bunChecksumAmd64Baseline}"
      fi
      ;;
    aarch64) bunName="bun-linux-aarch64"; bunChecksum="${bunChecksumArm64}" ;;
    *)
      >&2 echo "Unsupported architecture: $(uname -m)"
      exit 1
      ;;
  esac

  install-package ca-certificates
  install-package curl
  install-package unzip

  bunDirectory=$(mktemp -d)
  echo "Downloading Bun ${bunVersion}: ${bunName}"
  curl -Lsf "https://github.com/oven-sh/bun/releases/download/bun-v${bunVersion}/${bunName}.zip" -o "${bunDirectory}/bun.zip"
  echo "Verifying checksum of: ${bunName}.zip"
  echo "${bunChecksum}  ${bunDirectory}/bun.zip" | sha256sum --check --strict

  echo "Installing Bun ${bunVersion}"
  unzip -q "${bunDirectory}/bun.zip" -d "${bunDirectory}"
  install -m 0755 "${bunDirectory}/${bunName}/bun" /usr/local/bin/bun
  rm -rf "${bunDirectory}"
fi

ln -sf /usr/local/bin/bun /usr/local/bin/bunx
bun --version
