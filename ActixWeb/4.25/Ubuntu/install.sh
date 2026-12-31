#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
rustFramework="ActixWeb"
rustFrameworkVersion="4.25"
# Actix Web 4.25 needs Rust 1.89 or newer, SQLx 0.9 of the demo 1.94
rustFrameworkRustVersion="1.94"
rustPackages="cargo add --quiet actix-web@4.25"
rustTestPackages="true"
frameworkName="actixweb"
}

source "${cosysesPath}/Rust/web/install-base.sh"
