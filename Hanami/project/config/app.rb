# frozen_string_literal: true

require "hanami"
require "rack/protection"

module Main
  class App < Hanami::App
    # Requests for other host names are refused, and forms sent by pages of other sites
    unless Hanami.env?(:test)
      config.middleware.use Rack::Protection::HostAuthorization, permitted_hosts: settings.app_hosts.split(","), logging: false
    end
    config.middleware.use Rack::Protection::HttpOrigin
  end
end
