#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
dotNetFramework="Orleans"
dotNetDirectory="Orleans"
# Made for .NET 9, which gets no security fixes anymore, and runs with .NET 10, too
dotNetVersion="10.0"
dotNetTemplates=( web )
dotNetPackages=( "Microsoft.Orleans.Server 9.0.*" )
dotNetPage="yes"
frameworkName="orleans"
}

source "${cosysesPath}/DotNet/web/install-base.sh"
