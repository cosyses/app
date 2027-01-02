#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
dotNetFramework="ASP.NET Core"
dotNetDirectory="AspNetCore"
dotNetVersion="9.0"
dotNetTemplates=( webapp mvc blazor webapi )
frameworkName="aspnetcore"
# Supported until November 2026
frameworkOutdated="ASP.NET Core 9.0"
}

source "${cosysesPath}/DotNet/web/install-base.sh"
