#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
dotNetFramework="Carter"
dotNetDirectory="Carter"
# Carter 11.0 only runs with .NET 11
dotNetVersion="11.0"
dotNetTemplates=( web )
dotNetPackages=( "Carter 11.0.*" )
dotNetPage="yes"
frameworkName="carter"
}

source "${cosysesPath}/DotNet/web/install-base.sh"
