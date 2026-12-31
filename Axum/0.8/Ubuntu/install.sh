#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
rustFramework="Axum"
rustFrameworkVersion="0.8"
# Axum 0.8 needs Rust 1.80 or newer, the edition of new projects 1.85, SQLx 0.9 of the demo 1.94
rustFrameworkRustVersion="1.94"
rustPackages="cargo add --quiet axum@0.8 && cargo add --quiet tokio@1 --features macros,net,rt-multi-thread"
rustTestPackages="cargo add --quiet --dev tower@0.5 --features util"
frameworkName="axum"
}

source "${cosysesPath}/Rust/web/install-base.sh"
