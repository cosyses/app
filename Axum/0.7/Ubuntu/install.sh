#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
rustFramework="Axum"
rustFrameworkVersion="0.7"
# Axum 0.7 needs an older one, the edition of new projects Rust 1.85, SQLx 0.9 of the demo 1.94
rustFrameworkRustVersion="1.94"
rustPackages="cargo add --quiet axum@0.7 && cargo add --quiet tokio@1 --features macros,net,rt-multi-thread"
rustTestPackages="cargo add --quiet --dev tower@0.5 --features util"
frameworkName="axum"
}

source "${cosysesPath}/Rust/web/install-base.sh"
