require "rack/protection"
require "roda"

class App < Roda
  # Requests for other host names are refused, and forms sent by pages of other sites
  use Rack::Protection::HostAuthorization, permitted_hosts: ENV.fetch("APP_HOSTS", "localhost").split(","), logging: false
  use Rack::Protection::HttpOrigin

  plugin :json

  route do |r|
    r.root do
      { roda: Roda::RodaVersion }
    end
  end
end
