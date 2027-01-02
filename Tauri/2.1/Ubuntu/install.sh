#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
tauriVersion="2.1"
tauriRustVersion="1.92"
# New projects are created with this version of create-tauri-app
tauriCreateVersion="4.7"
# Tauri 2.1 accepts newer versions of its own crates, but does not compile with them
tauriRustEdition="2021"
tauriPluginOpenerVersion="2.2.2"
tauriCrates=( tauri-runtime-wry@2.2.0 tauri-runtime@2.2.0 tauri-build@2.0.3 tauri-macros@2.0.3 tauri-codegen@2.0.3 tauri-utils@2.1.0 )
frameworkOutdated="Tauri 2.1"
}

source "${cosysesPath}/Tauri/install-base.sh"
