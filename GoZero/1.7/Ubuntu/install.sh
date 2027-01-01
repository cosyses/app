#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
goFramework="GoZero"
goFrameworkModule="github.com/zeromicro/go-zero"
goFrameworkVersion="1.7"
# The new project uses the cross origin protection of the standard library, which needs Go 1.25 or newer
goFrameworkGoVersion="1.25"
goVariables="PORT, MODE"
goModeVariable="MODE"
goModeProduction="pro"
goModeDevelopment="dev"
goDemoFiles=( handlers.go api_test.go )
goDemoChanges="demo-1.7"
frameworkName="gozero"
}

source "${cosysesPath}/Go/web/install-base.sh"
