#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
electronVersion="33.3"
# New projects are created with this version of Electron Forge
electronForgeVersion="8.1"
frameworkOutdated="Electron 33.3"
}

source "${cosysesPath}/Electron/install-base.sh"
