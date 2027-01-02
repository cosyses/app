# frozen_string_literal: true

require "hanami"
require "rack/protection"

module Main
  # Refuses requests for other host names. The gem rack-protection can do that from version 4.1 on, which needs a newer
  # Rack than Hanami 2.2
  class HostAuthorization
    def initialize(app, permitted_hosts)
      @app = app
      @permitted_hosts = permitted_hosts.map(&:downcase)
    end

    def call(env)
      hosts = [env["HTTP_HOST"], *env["HTTP_X_FORWARDED_HOST"]&.split(",")].map { |host| host.to_s.strip.sub(/:\d+\z/, "").downcase }
      return @app.call(env) if hosts.all? { |host| @permitted_hosts.include?(host) }

      [403, {"content-type" => "text/plain"}, ["Host not permitted"]]
    end
  end

  class App < Hanami::App
    # Requests for other host names are refused, and forms sent by pages of other sites
    config.middleware.use HostAuthorization, settings.app_hosts.split(",") unless Hanami.env?(:test)
    config.middleware.use Rack::Protection::HttpOrigin
  end
end
