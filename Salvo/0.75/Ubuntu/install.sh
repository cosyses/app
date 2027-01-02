#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
rustFramework="Salvo"
rustFrameworkVersion="0.75"
# Salvo 0.75 needs an older one, the edition of new projects Rust 1.85, SQLx 0.9 of the demo 1.94
rustFrameworkRustVersion="1.94"
rustPackages="cargo add --quiet salvo@0.75 --features affix-state && cargo add --quiet tokio@1 --features macros,rt-multi-thread"
rustTestPackages="cargo add --quiet --dev salvo@0.75 --features test"
# The former name of the method
rustDemoCommand="sed -i 's/get_typed::</obtain::</' src/main.rs"
frameworkName="salvo"
frameworkOutdated="Salvo 0.75"
}

source "${cosysesPath}/Rust/web/install-base.sh"
