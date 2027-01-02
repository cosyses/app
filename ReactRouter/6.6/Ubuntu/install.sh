#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
viteTitle="React Router"
# React Router 6 is a library for applications in the browser, the server came with version 7
# The template of the beginning of 2023, newer ones need a newer version
viteCreateVersion="4.0"
viteHostsConfig="yes"
viteTemplate="react-ts"
viteProjectPath="${cosysesPath}/ReactRouter/project-6"
viteDemoPath="${cosysesPath}/ReactRouter/demo-6"
viteStyleFile="src/index.css"
vitePackages="'dependencies.react=~18.2.0' 'dependencies.react-dom=~18.2.0' 'dependencies.react-router-dom=~6.6.2'"
frameworkName="reactrouter"
}

source "${cosysesPath}/Node.js/vite-base.sh"
