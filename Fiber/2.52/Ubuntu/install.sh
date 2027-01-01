#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
goFramework="Fiber"
goFrameworkModule="github.com/gofiber/fiber/v2"
goFrameworkVersion="2.52"
# The new project uses the cross origin protection of the standard library, which needs Go 1.25 or newer
goFrameworkGoVersion="1.25"
goVariables="PORT"
goProjectSuffix="-2"
frameworkName="fiber"
}

source "${cosysesPath}/Go/web/install-base.sh"
