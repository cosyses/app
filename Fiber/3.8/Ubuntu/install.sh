#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
goFramework="Fiber"
goFrameworkModule="github.com/gofiber/fiber/v3"
goFrameworkVersion="3.8"
goFrameworkGoVersion="1.26"
goVariables="PORT"
frameworkName="fiber"
}

source "${cosysesPath}/Go/web/install-base.sh"
