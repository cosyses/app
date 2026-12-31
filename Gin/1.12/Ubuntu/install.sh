#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
goFramework="Gin"
goFrameworkModule="github.com/gin-gonic/gin"
goFrameworkVersion="1.12"
# The new project uses the cross origin protection of the standard library, which needs Go 1.25 or newer
goFrameworkGoVersion="1.25"
goVariables="PORT, GIN_MODE"
goModeVariable="GIN_MODE"
goModeProduction="release"
goModeDevelopment="debug"
frameworkName="gin"
}

source "${cosysesPath}/Go/web/install-base.sh"
