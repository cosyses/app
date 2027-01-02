#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
viteTitle="Lit"
# The template of the beginning of 2023, newer ones need a newer version
viteCreateVersion="4.0"
viteHostsConfig="yes"
viteTemplate="lit-ts"
# Its template builds a library instead of an application
viteProjectPath="${cosysesPath}/Lit/project-2"
viteDemoPath="${cosysesPath}/Lit/demo"
# Its template has another icon
viteCommand="sed -i s,/favicon.svg,/vite.svg, index.html"
viteStyleFile="src/index.css"
vitePackages="'dependencies.lit=~2.5.0'"
frameworkName="lit"
}

source "${cosysesPath}/Node.js/vite-base.sh"
