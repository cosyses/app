#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
trunkFramework="Leptos"
trunkPackages="cargo add --quiet leptos@0.0.22 --features stable"
# The files of the project run in the browser only, cargo-leptos came with newer versions
trunkSuffix="0.0"
frameworkName="leptos"
}

source "${cosysesPath}/Rust/trunk/install-base.sh"
