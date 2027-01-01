#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
rubyFramework="Sinatra"
rubyFrameworkVersion="4.1"
# Sinatra 4.1 itself runs with Ruby 2.7.8, the current Puma and pg need a newer one
rubyFrameworkRubyVersion="3.2"
rubyGems=( "sinatra ~> 4.1.0" "sinatra-contrib ~> 4.1.0" )
rubySessionSecret="yes"
frameworkName="sinatra"
frameworkPort="4567"
frameworkOutdated="Sinatra 4.1"
}

source "${cosysesPath}/Ruby/web/install-base.sh"
