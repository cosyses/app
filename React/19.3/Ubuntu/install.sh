#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
viteTitle="React"
viteTemplate="react-ts"
viteDemoPath="${cosysesPath}/React/demo"
viteStyleFile="src/index.css"
vitePackages="'dependencies.react=~19.3.0' 'dependencies.react-dom=~19.3.0'"
frameworkName="react"
}

source "${cosysesPath}/Node.js/vite-base.sh"
