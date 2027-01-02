#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
viteTitle="Preact"
# The template of the beginning of 2023, newer ones need a newer version
viteCreateVersion="4.0"
viteHostsConfig="yes"
viteTemplate="preact-ts"
viteDemoPath="${cosysesPath}/Preact/demo"
viteStyleFile="src/index.css"
vitePackages="'dependencies.preact=~10.11.3'"
frameworkName="preact"
}

source "${cosysesPath}/Node.js/vite-base.sh"
