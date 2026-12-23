#!/bin/bash -e

# Installs an Erlang/OTP build of the Hex team (builds.hex.pm) for the Ubuntu release and the machine's architecture
# (amd64, arm64), checked against its SHA-256, to /usr/local/lib/erlang and links its programs to /usr/local/bin.
# Set by the version's wrapper: erlangVersion (the full release, e.g. 29.2.1), erlangBuildRelease (the Ubuntu release of
# the build), erlangChecksumAmd64, erlangChecksumArm64.

if [[ -z "${erlangVersion}" ]] || [[ -z "${erlangBuildRelease}" ]] || [[ -z "${erlangChecksumAmd64}" ]] || [[ -z "${erlangChecksumArm64}" ]]; then
  >&2 echo "No Erlang version, build release and checksums set!"
  exit 1
fi

erlangPath="/usr/local/lib/erlang"
erlangVersionFile="${erlangPath}/cosyses-version"

install-package ca-certificates
install-package curl
# Named libssl3t64 since Ubuntu 24.04
for sslPackage in libssl3t64 libssl3; do
  if apt-cache pkgnames "${sslPackage}" | grep -qx "${sslPackage}"; then
    install-package "${sslPackage}"
    break
  fi
done
install-package libncurses6
install-package libstdc++6

if [[ -f "${erlangVersionFile}" ]] && [[ "$(cat "${erlangVersionFile}")" == "${erlangVersion}" ]]; then
  echo "Erlang ${erlangVersion} already installed"
else
  case "$(uname -m)" in
    x86_64) erlangArchitecture="amd64"; erlangChecksum="${erlangChecksumAmd64}" ;;
    aarch64) erlangArchitecture="arm64"; erlangChecksum="${erlangChecksumArm64}" ;;
    *)
      >&2 echo "Unsupported architecture: $(uname -m)"
      exit 1
      ;;
  esac

  erlangFile=$(mktemp)
  echo "Downloading Erlang ${erlangVersion} for ${erlangArchitecture}"
  curl -Lsf "https://builds.hex.pm/builds/otp/${erlangArchitecture}/ubuntu-${erlangBuildRelease}/OTP-${erlangVersion}.tar.gz" -o "${erlangFile}"
  echo "Verifying checksum of: OTP-${erlangVersion}.tar.gz"
  echo "${erlangChecksum}  ${erlangFile}" | sha256sum --check --strict

  echo "Installing Erlang ${erlangVersion}"
  rm -rf "${erlangPath}"
  mkdir -p "${erlangPath}"
  tar -C "${erlangPath}" --strip-components=1 --no-same-owner -xzf "${erlangFile}"
  rm -f "${erlangFile}"
  # Writes the path of the installation into the start scripts
  "${erlangPath}/Install" -minimal "${erlangPath}"
  echo "${erlangVersion}" > "${erlangVersionFile}"
fi

for erlangProgram in "${erlangPath}/bin"/*; do
  if [[ -f "${erlangProgram}" ]] && [[ -x "${erlangProgram}" ]]; then
    ln -sf "${erlangProgram}" "/usr/local/bin/$(basename "${erlangProgram}")"
  fi
done

erl -noshell -eval 'io:format("Erlang/OTP ~s~n", [erlang:system_info(otp_release)]), halt().'
