#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
goFramework="Huma"
goFrameworkModule="github.com/danielgtaylor/huma/v2"
goFrameworkVersion="2.27"
# The new project uses the cross origin protection of the standard library, which needs Go 1.25 or newer
goFrameworkGoVersion="1.25"
goVariables="PORT"
goDemoFiles=( handlers.go api_test.go )
frameworkName="huma"
}

source "${cosysesPath}/Go/web/install-base.sh"
