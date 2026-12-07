#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Installs llama.cpp 1.1 (the official release binaries, checksum-verified) to /opt/llama.cpp/1.1.1/<backend> and links
its executables (llama-server, llama-cli, llama-bench, llama-quantize, …) to /usr/local/bin.

The vulkan backend runs models on GPUs through Vulkan. It installs the Vulkan loader; the GPU's driver (Mesa or the
vendor's) has to be installed separately.

OPTIONS:
  --help     Show this message
  --backend  Backend: cpu or vulkan, default: cpu

Example: ${scriptFileName} --backend vulkan
EOF
}

backend=

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

source "${cosysesPath}/prepare-parameters.sh"

if [[ -z "${backend}" ]]; then
  backend="cpu"
fi

# llama.cpp builds every commit (b<number>); a release is one of these builds, whose release page holds the binaries
llamaCppVersion="1.1.1"
llamaCppBuild="b12977"
llamaCppBackend="${backend}"
llamaCppChecksumCpuAmd64="59087e9af2e630a53bc41949c297b69a34d8c2b5aa6b60e1aa1fe11804d0a76b"
llamaCppChecksumCpuArm64="529eec8ca95e3efda5bfe0adc5d9b14ea034dfeb43d6916028f75e74aa071b8d"
llamaCppChecksumVulkanAmd64="0c594d3959fc30b3bec61f7a6a488552bc78d97f3793ebd9e96400a4c168381a"
llamaCppChecksumVulkanArm64="de471cf4f19b56cf41e08ea224ab821977a5d04073e493719e1b37fea0148611"

source "${cosysesPath}/llama.cpp/Ubuntu/install-base.sh"
