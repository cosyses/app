#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
viteTitle="React"
# The template of the beginning of 2023, newer ones need a newer version
viteCreateVersion="4.0"
viteHostsConfig="yes"
viteTemplate="react-ts"
viteDemoPath="${cosysesPath}/React/demo-18"
viteStyleFile="src/index.css"
vitePackages="'dependencies.react=~18.2.0' 'dependencies.react-dom=~18.2.0'"
frameworkName="react"
}

source "${cosysesPath}/Node.js/vite-base.sh"
