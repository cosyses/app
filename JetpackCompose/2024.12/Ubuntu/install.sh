#!/bin/bash -e

# The versions of the libraries are in the build files of the template (JetpackCompose/project-2024.12)
# Used by the sourced script
# shellcheck disable=SC2034
{
composeProjectSuffix="2024.12"
composeGradleVersion="8.10.2"
composeAndroidPackages=( "platforms;android-35" "build-tools;34.0.0" )
# In this version the text of an item is a named parameter
composeDemoChanges='/^ +ListItem\(/,/^ +\}$/{s/ListItem\(.*/ListItem(headlineContent = {/; s/^( +)\}$/\1}, supportingContent = { Text(format(note.created)) })/}'
}

source "${cosysesPath}/JetpackCompose/install-base.sh"
