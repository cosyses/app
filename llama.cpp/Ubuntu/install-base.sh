#!/bin/bash -e

# Installs the official llama.cpp release binaries for Ubuntu (amd64, arm64), checked against their SHA-256, to
# /opt/llama.cpp/<version>/<backend> and links the executables (llama-server, llama-cli, llama-bench, llama-quantize, …)
# to /usr/local/bin. The binaries find their libraries next to themselves ($ORIGIN), so the links work.
# Set by the version's wrapper: llamaCppVersion (the full release, e.g. 1.1.1), llamaCppBuild (the build the release
# was made from, e.g. b12977, whose release holds the binaries), llamaCppBackend (cpu or vulkan) and
# llamaCppChecksumCpuAmd64, llamaCppChecksumCpuArm64, llamaCppChecksumVulkanAmd64, llamaCppChecksumVulkanArm64.

if [[ -z "${llamaCppVersion}" ]] || [[ -z "${llamaCppBuild}" ]] || [[ -z "${llamaCppBackend}" ]]; then
  >&2 echo "No llama.cpp version, build and backend set!"
  exit 1
fi

if [[ -z "${llamaCppChecksumCpuAmd64}" ]] || [[ -z "${llamaCppChecksumCpuArm64}" ]] || \
   [[ -z "${llamaCppChecksumVulkanAmd64}" ]] || [[ -z "${llamaCppChecksumVulkanArm64}" ]]; then
  >&2 echo "No llama.cpp checksums set!"
  exit 1
fi

architecture=$(dpkg --print-architecture)
case "${architecture}/${llamaCppBackend}" in
  amd64/cpu) llamaCppPlatform="ubuntu-x64"; llamaCppChecksum="${llamaCppChecksumCpuAmd64}" ;;
  arm64/cpu) llamaCppPlatform="ubuntu-arm64"; llamaCppChecksum="${llamaCppChecksumCpuArm64}" ;;
  amd64/vulkan) llamaCppPlatform="ubuntu-vulkan-x64"; llamaCppChecksum="${llamaCppChecksumVulkanAmd64}" ;;
  arm64/vulkan) llamaCppPlatform="ubuntu-vulkan-arm64"; llamaCppChecksum="${llamaCppChecksumVulkanArm64}" ;;
  */cpu|*/vulkan)
    >&2 echo "Unsupported architecture: ${architecture}"
    exit 1
    ;;
  *)
    >&2 echo "Unsupported backend: ${llamaCppBackend} (use cpu or vulkan)"
    exit 1
    ;;
esac

installPath="/opt/llama.cpp/${llamaCppVersion}/${llamaCppBackend}"

install-package ca-certificates
install-package wget
# The CPU backend uses OpenMP
install-package libgomp1
if [[ "${llamaCppBackend}" == "vulkan" ]]; then
  # The loader; the GPU's Vulkan driver (Mesa or the vendor's) has to be installed separately
  install-package libvulkan1
fi

if [[ -x "${installPath}/llama-server" ]]; then
  echo "llama.cpp ${llamaCppVersion} (${llamaCppBackend}) already installed at: ${installPath}"
else
  llamaCppArchive="llama-${llamaCppBuild}-bin-${llamaCppPlatform}.tar.gz"
  downloadPath=$(mktemp -d)
  echo "Downloading llama.cpp ${llamaCppVersion} (build ${llamaCppBuild}, ${llamaCppBackend}) for ${architecture}"
  wget -nv "https://github.com/ggml-org/llama.cpp/releases/download/${llamaCppBuild}/${llamaCppArchive}" \
    -O "${downloadPath}/${llamaCppArchive}" 2>&1
  echo "Verifying checksum of: ${llamaCppArchive}"
  echo "${llamaCppChecksum}  ${downloadPath}/${llamaCppArchive}" | sha256sum --check --strict
  tar -xzf "${downloadPath}/${llamaCppArchive}" -C "${downloadPath}"
  echo "Extracting to: ${installPath}"
  mkdir -p "$(dirname "${installPath}")"
  rm -rf "${installPath}"
  mv "${downloadPath}/llama-${llamaCppBuild}" "${installPath}"
  rm -rf "${downloadPath}"
fi

echo "Linking executables to: /usr/local/bin"
find "${installPath}" -maxdepth 1 -type f -executable ! -name '*.so*' -printf '%f\n' | sort | while read -r executable; do
  ln -sfn "${installPath}/${executable}" "/usr/local/bin/${executable}"
done

llama-server --version 2>&1
