#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
goFramework="Echo"
goFrameworkModule="github.com/labstack/echo/v5"
goFrameworkVersion="5.5"
goFrameworkGoVersion="1.25"
goVariables="PORT"
frameworkName="echo"
}

source "${cosysesPath}/Go/web/install-base.sh"
