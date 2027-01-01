#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
rustFramework="Salvo"
rustFrameworkVersion="1.3"
# Salvo 1.3 needs Rust 1.95 or newer
rustFrameworkRustVersion="1.95"
rustPackages="cargo add --quiet salvo@1.3 --features affix-state && cargo add --quiet tokio@1 --features macros,rt-multi-thread"
rustTestPackages="true"
frameworkName="salvo"
}

source "${cosysesPath}/Rust/web/install-base.sh"
