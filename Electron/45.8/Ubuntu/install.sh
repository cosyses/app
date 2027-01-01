#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
electronVersion="45.8"
# New projects are created with this version of Electron Forge
# shellcheck disable=SC2034
electronForgeVersion="8.1"

source "${cosysesPath}/Electron/install-base.sh"
