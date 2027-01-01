#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
tauriVersion="2.13"
# shellcheck disable=SC2034
tauriRustVersion="1.92"
# New projects are created with this version of create-tauri-app
# shellcheck disable=SC2034
tauriCreateVersion="4.7"

source "${cosysesPath}/Tauri/install-base.sh"
