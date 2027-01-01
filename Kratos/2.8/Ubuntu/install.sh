#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
goFramework="Kratos"
goFrameworkModule="github.com/go-kratos/kratos/v2"
goFrameworkVersion="2.8"
# The new project uses the cross origin protection of the standard library, which needs Go 1.25 or newer
goFrameworkGoVersion="1.25"
goVariables="PORT"
# The gRPC version of Kratos 2.8 does not build with the version of golang.org/x/net that Air needs
goModules=( google.golang.org/grpc@v1 )
goDemoFiles=( handlers.go api_test.go )
goProjectSuffix="-2"
frameworkName="kratos"
frameworkOutdated="Kratos 2.8"
}

source "${cosysesPath}/Go/web/install-base.sh"
