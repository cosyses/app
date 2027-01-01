#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
dotNetFramework="FastEndpoints"
dotNetDirectory="FastEndpoints"
dotNetVersion="10.0"
dotNetTemplates=( web )
dotNetPackages=( "FastEndpoints 9.0.*" )
dotNetPage="yes"
frameworkName="fastendpoints"
}

source "${cosysesPath}/DotNet/web/install-base.sh"
