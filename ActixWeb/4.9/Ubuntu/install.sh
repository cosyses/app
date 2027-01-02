#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
rustFramework="ActixWeb"
rustFrameworkVersion="4.9"
# Actix Web 4.9 needs an older one, the edition of new projects Rust 1.85, SQLx 0.9 of the demo 1.94
rustFrameworkRustVersion="1.94"
rustPackages="cargo add --quiet actix-web@~4.9.0"
rustTestPackages="true"
frameworkName="actixweb"
frameworkOutdated="Actix Web 4.9"
}

source "${cosysesPath}/Rust/web/install-base.sh"
