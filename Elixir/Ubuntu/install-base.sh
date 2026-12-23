#!/bin/bash -e

# Installs the official precompiled Elixir release for an Erlang/OTP release, checked against its SHA-256, to
# /usr/local/lib/elixir and links its programs to /usr/local/bin.
# Set by the version's wrapper: elixirVersion (the full release, e.g. 1.20.5), elixirOtpRelease (the major version of
# Erlang/OTP it was compiled for), elixirChecksum.

if [[ -z "${elixirVersion}" ]] || [[ -z "${elixirOtpRelease}" ]] || [[ -z "${elixirChecksum}" ]]; then
  >&2 echo "No Elixir version, OTP release and checksum set!"
  exit 1
fi

if ! command -v erl >/dev/null 2>&1; then
  >&2 echo "Elixir needs Erlang, install it first (e.g. cosyses Erlang 29.2)"
  exit 1
fi

installedOtpRelease=$(erl -noshell -eval 'io:format("~s", [erlang:system_info(otp_release)]), halt().')
if [[ "${installedOtpRelease}" != "${elixirOtpRelease}" ]]; then
  >&2 echo "Elixir ${elixirVersion} is installed for Erlang/OTP ${elixirOtpRelease}, found: ${installedOtpRelease}"
  exit 1
fi

elixirPath="/usr/local/lib/elixir"

if [[ -f "${elixirPath}/VERSION" ]] && [[ "$(cat "${elixirPath}/VERSION")" == "${elixirVersion}" ]]; then
  echo "Elixir ${elixirVersion} already installed"
else
  install-package ca-certificates
  install-package curl
  install-package unzip

  elixirFile=$(mktemp)
  echo "Downloading Elixir ${elixirVersion} for Erlang/OTP ${elixirOtpRelease}"
  curl -Lsf "https://github.com/elixir-lang/elixir/releases/download/v${elixirVersion}/elixir-otp-${elixirOtpRelease}.zip" -o "${elixirFile}"
  echo "Verifying checksum of: elixir-otp-${elixirOtpRelease}.zip"
  echo "${elixirChecksum}  ${elixirFile}" | sha256sum --check --strict

  echo "Installing Elixir ${elixirVersion}"
  rm -rf "${elixirPath}"
  mkdir -p "${elixirPath}"
  unzip -q "${elixirFile}" -d "${elixirPath}"
  rm -f "${elixirFile}"
fi

for elixirProgram in elixir elixirc iex mix; do
  ln -sf "${elixirPath}/bin/${elixirProgram}" "/usr/local/bin/${elixirProgram}"
done

# Elixir warns about file names if the locale is not UTF-8
LC_ALL=C.UTF-8 elixir --version
