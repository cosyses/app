#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
trunkFramework="Yew"
trunkPackages="cargo add --quiet yew@0.20 --features csr"
# The former name of the macro
trunkChange='s/^#\[component\]$/#[function_component]/'
frameworkName="yew"
}

source "${cosysesPath}/Rust/trunk/install-base.sh"
