#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
rustFramework="Poem"
rustFrameworkVersion="3.1"
# Poem 3.1 needs Rust 1.85 or newer, SQLx 0.9 of the demo 1.94
rustFrameworkRustVersion="1.94"
rustPackages="cargo add --quiet poem@3.1 && cargo add --quiet tokio@1 --features macros,rt-multi-thread"
rustTestPackages="cargo add --quiet --dev poem@3.1 --features test"
frameworkName="poem"
}

source "${cosysesPath}/Rust/web/install-base.sh"
