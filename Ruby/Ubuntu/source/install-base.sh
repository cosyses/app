#!/bin/bash -e

# Builds an official Ruby source release, checked against its SHA-256, and installs it to /usr/local, for releases
# without packages of the version. Set by the version's wrapper: rubyVersion (the full release, e.g. 4.0.10),
# rubyChecksum (of the .tar.xz).

if [[ -z "${rubyVersion}" ]] || [[ -z "${rubyChecksum}" ]]; then
  >&2 echo "No Ruby version and checksum set!"
  exit 1
fi

install-package ca-certificates
install-package curl
install-package xz-utils
install-package build-essential
install-package pkg-config
install-package libssl-dev
install-package libyaml-dev
install-package libffi-dev
install-package libgmp-dev
install-package zlib1g-dev

if [[ -x /usr/local/bin/ruby ]] && [[ "$(/usr/local/bin/ruby -e 'print RUBY_VERSION')" == "${rubyVersion}" ]]; then
  echo "Ruby ${rubyVersion} already installed"
else
  rubyDirectory=$(mktemp -d)
  echo "Downloading Ruby ${rubyVersion}"
  curl -Lsf "https://cache.ruby-lang.org/pub/ruby/${rubyVersion%.*}/ruby-${rubyVersion}.tar.xz" -o "${rubyDirectory}/ruby.tar.xz"
  echo "Verifying checksum of: ruby-${rubyVersion}.tar.xz"
  echo "${rubyChecksum}  ${rubyDirectory}/ruby.tar.xz" | sha256sum --check --strict
  tar -C "${rubyDirectory}" -xJf "${rubyDirectory}/ruby.tar.xz"

  # One job per processor, but not more than one per GB of available memory
  buildJobs=$(nproc)
  memoryJobs=$(awk '/^MemAvailable:/ {jobs = int($2 / 1048576); print (jobs < 1) ? 1 : jobs}' /proc/meminfo)
  if [[ -n "${memoryJobs}" ]] && [[ "${memoryJobs}" -lt "${buildJobs}" ]]; then
    buildJobs="${memoryJobs}"
  fi

  echo "Building Ruby ${rubyVersion} with ${buildJobs} jobs"
  cd "${rubyDirectory}/ruby-${rubyVersion}"
  ./configure --prefix=/usr/local --disable-install-doc --enable-shared > configure.log 2>&1 || { tail -n 50 configure.log; exit 1; }
  make -j"${buildJobs}" > make.log 2>&1 || { tail -n 50 make.log; exit 1; }
  make install > install.log 2>&1 || { tail -n 50 install.log; exit 1; }
  cd /
  rm -rf "${rubyDirectory}"
  ldconfig
fi

/usr/local/bin/ruby --version
/usr/local/bin/bundle --version
