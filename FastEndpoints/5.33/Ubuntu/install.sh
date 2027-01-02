#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
dotNetFramework="FastEndpoints"
dotNetDirectory="FastEndpoints"
# Made for .NET 9, which gets no security fixes anymore, and runs with .NET 10, too
dotNetVersion="10.0"
dotNetTemplates=( web )
dotNetPackages=( "FastEndpoints 5.33.*" )
dotNetPage="yes"
# Sends its answers with other methods than newer versions
dotNetSuffix="5.33"
frameworkName="fastendpoints"
}

source "${cosysesPath}/DotNet/web/install-base.sh"
