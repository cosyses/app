#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
goFramework="Goa"
goFrameworkModule="goa.design/goa/v3"
goFrameworkVersion="3.19"
# The new project uses the cross origin protection of the standard library, which needs Go 1.25 or newer
goFrameworkGoVersion="1.25"
goVariables="PORT"
goDemoFiles=( handlers.go api_test.go )
# The older one Goa 3.19 asks for can not be built with Go 1.25 or newer
goModules=( golang.org/x/tools@latest )
goTool="goa.design/goa/v3/cmd/goa"
goGenerate="yes"
frameworkName="goa"
}

source "${cosysesPath}/Go/web/install-base.sh"
