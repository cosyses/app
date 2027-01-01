#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
viteTitle="Stimulus"
viteTemplate="vanilla-ts"
viteRemove="src/counter.ts src/assets public/icons.svg"
viteProjectPath="${cosysesPath}/Stimulus/project"
viteDemoPath="${cosysesPath}/Stimulus/demo"
viteStyleFile="src/style.css"
vitePackages="'dependencies[@hotwired/stimulus]=~3.2.2'"
frameworkName="stimulus"
}

source "${cosysesPath}/Node.js/vite-base.sh"
