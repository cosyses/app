#!/bin/bash -e

# The full release and the SHA256 checksums of its Linux archives (from the checksums file of the release)
syftVersion="1.58.0"
syftChecksumAmd64="8bf6b1b9f1cd0b9eaca595f8f4b45f5d2815850a5b0f78d31fac0023772d24e8"
syftChecksumArm64="3d9c44f7ce58599d3bd81461dfec1db79d0df5590485376831b079896448b1e2"

source "${cosysesPath}/Syft/Ubuntu/install-base.sh"
