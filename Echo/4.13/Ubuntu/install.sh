#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
goFramework="Echo"
goFrameworkModule="github.com/labstack/echo/v4"
goFrameworkVersion="4.13"
# The new project uses the cross origin protection of the standard library, which needs Go 1.25 or newer
goFrameworkGoVersion="1.25"
goVariables="PORT"
goProjectSuffix="-4"
frameworkName="echo"
frameworkOutdated="Echo 4.13"
}

source "${cosysesPath}/Go/web/install-base.sh"
