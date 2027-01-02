#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
trunkFramework="Yew"
trunkPackages="cargo add --quiet yew@0.23 --features csr"
frameworkName="yew"
}

source "${cosysesPath}/Rust/trunk/install-base.sh"
