#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
rubyFramework="Sinatra"
rubyFrameworkVersion="4.2"
# Sinatra 4.2 itself runs with Ruby 2.7.8, the current Puma and pg need a newer one
rubyFrameworkRubyVersion="3.2"
rubyGems=( "sinatra ~> 4.2.0" "sinatra-contrib ~> 4.2.0" )
rubySessionSecret="yes"
frameworkName="sinatra"
frameworkPort="4567"
}

source "${cosysesPath}/Ruby/web/install-base.sh"
