#!/bin/bash -e

# Used by the sourced scripts
# shellcheck disable=SC2034
ashVersion="3.43"
# New projects are created with this version of Phoenix, which needs Elixir 1.17 or newer
# shellcheck disable=SC2034
phoenixVersion="1.8"
# shellcheck disable=SC2034
phoenixElixirVersion="1.17"

source "${cosysesPath}/Ash/install-base.sh"
