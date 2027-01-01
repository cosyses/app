#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
dotNetFramework="Orleans"
dotNetDirectory="Orleans"
dotNetVersion="10.0"
dotNetTemplates=( web )
dotNetPackages=( "Microsoft.Orleans.Server 10.4.*" )
dotNetPage="yes"
frameworkName="orleans"
}

source "${cosysesPath}/DotNet/web/install-base.sh"
