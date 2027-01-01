#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
goFramework="Chi"
goFrameworkModule="github.com/go-chi/chi/v5"
goFrameworkVersion="5.2"
# The new project uses the cross origin protection of the standard library, which needs Go 1.25 or newer
goFrameworkGoVersion="1.25"
goVariables="PORT"
goDemoFiles=( handlers.go )
frameworkName="chi"
frameworkOutdated="Chi 5.2"
}

source "${cosysesPath}/Go/web/install-base.sh"
