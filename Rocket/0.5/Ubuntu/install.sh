#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
rustFramework="Rocket"
rustFrameworkVersion="0.5"
# Rocket 0.5 needs Rust 1.89 or newer, SQLx 0.9 of the demo 1.94
rustFrameworkRustVersion="1.94"
rustPackages="cargo add --quiet rocket@0.5"
rustTestPackages="true"
frameworkName="rocket"
# Rocket reads its configuration from these variables itself, and only listens on 127.0.0.1 without an address
rustPortVariable="ROCKET_PORT"
rustSettings=( "ROCKET_ADDRESS=0.0.0.0" )
}

source "${cosysesPath}/Rust/web/install-base.sh"
