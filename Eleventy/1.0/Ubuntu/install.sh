#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
siteTitle="Eleventy"
siteNodeVersion="12.0"
# Eleventy has no command that creates a project
siteCreateCommand="cp -r $(printf '%q' "${cosysesPath}/Eleventy/project-1") project"
sitePackages="'devDependencies[@11ty/eleventy]=~1.0.2'"
siteDemoPath="${cosysesPath}/Eleventy/demo-1"
siteDemoRemove="index.md"
siteCommand="node_modules/.bin/eleventy"
# It has options instead of commands, and its server always listens on all addresses
siteBuildCommand="--output=_site"
siteDevelopmentCommand="--serve --output=_site"
siteSourceOption="--input"
siteHostOption=""
siteBuildPath="_site"
siteHostNote="(not used, the development server of Eleventy answers every name)"
frameworkName="eleventy"
frameworkPort="8080"
}

source "${cosysesPath}/Node.js/site-base.sh"
