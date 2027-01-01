#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
dotNetFramework="ASP.NET Core"
dotNetDirectory="AspNetCore"
dotNetVersion="10.0"
dotNetTemplates=( webapp mvc blazor webapi )
frameworkName="aspnetcore"
}

source "${cosysesPath}/DotNet/web/install-base.sh"
