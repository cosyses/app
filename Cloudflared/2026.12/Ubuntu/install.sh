#!/bin/bash -e

# The full release and the SHA256 checksums of its Linux binaries (from the release notes)
cloudflaredVersion="2026.12.0"
cloudflaredChecksumAmd64="55a73f40dfac9bee4a3bde83d8e8ff9364ba35816c4921adca949dc4fb9ba3ef"
cloudflaredChecksumArm64="113022beb797eb4bb1fa4a32f451aac7ea013dbfad1a55ee22b59c424bf2d373"

source "${cosysesPath}/Cloudflared/Ubuntu/install-base.sh"
