#!/bin/bash -e

# The full release and the SHA256 checksums of its Linux archives (digests of the release assets)
runnerVersion="2.338.2"
runnerChecksumX64="baebf204307bac6193480852732f0aba2ae97b6c5597c244f4d5558390147c40"
runnerChecksumArm64="670adb2f268fe21dcbb58b3db0e0aa9d5b3bddfe2c651481336e561ff86de945"

source "${cosysesPath}/GitHubRunner/Ubuntu/install-base.sh"
