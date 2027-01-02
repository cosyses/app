#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
dioxusVersion="0.6"
# Has other functions for its server than newer versions
dioxusDemoSuffix="0.6"
}

source "${cosysesPath}/Dioxus/install-base.sh"
