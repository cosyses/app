#!/bin/bash -e

# The new project uses the cross origin protection of the standard library, which needs Go 1.25 or newer
ginVersion="1.12"
ginGoVersion="1.25"

source "${cosysesPath}/Gin/install-base.sh"
