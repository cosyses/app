#!/bin/bash -e

# The full release and the SHA256 checksums of its Linux archives (from the checksums file of the release)
nucleiVersion="3.11.1"
nucleiChecksumAmd64="ea63d4ae232808cd7c6bc00d0142428e231fab59dae01042246097d195835ab6"
nucleiChecksumArm64="8044e3d9768ba0a744b2872c1a87e813006f013da97ca9f50f7661a4203bec07"

source "${cosysesPath}/Nuclei/Ubuntu/install-base.sh"
