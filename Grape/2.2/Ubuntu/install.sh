#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
rubyFramework="Grape"
rubyFrameworkVersion="2.2"
# Grape 2.2 itself runs with Ruby 2.7, the current Puma and pg need a newer one
rubyFrameworkRubyVersion="3.2"
rubyGems=( "grape ~> 2.2.0" "rack-protection ~> 4.2" "rack-unreloader ~> 2.1" "tilt ~> 2.0" )
rubyDemoSuffix="-2"
frameworkName="grape"
frameworkPort="9292"
}

source "${cosysesPath}/Ruby/web/install-base.sh"
