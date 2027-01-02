#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
dotNetFramework="Carter"
dotNetDirectory="Carter"
# Made for .NET 9, which gets no security fixes anymore, and runs with .NET 10, too
dotNetVersion="10.0"
dotNetTemplates=( web )
dotNetPackages=( "Carter 9.0.*" )
dotNetPage="yes"
frameworkName="carter"
}

source "${cosysesPath}/DotNet/web/install-base.sh"
