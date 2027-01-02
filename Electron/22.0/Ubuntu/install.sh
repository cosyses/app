#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
electronVersion="22.0"
# New projects are created with this version of Electron Forge
electronForgeVersion="8.1"
}

source "${cosysesPath}/Electron/install-base.sh"
