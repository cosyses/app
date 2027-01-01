#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
viteTitle="React"
viteTemplate="react-ts"
viteDemoPath="${cosysesPath}/React/demo"
viteStyleFile="src/index.css"
vitePackages="'dependencies.react=~19.0.9' 'dependencies.react-dom=~19.0.9'"
frameworkName="react"
}

source "${cosysesPath}/Node.js/vite-base.sh"
