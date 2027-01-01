require "grape"
require "rack/protection"

class App < Grape::API
  # Requests for other host names are refused, and forms sent by pages of other sites
  use Rack::Protection::HostAuthorization, permitted_hosts: ENV.fetch("APP_HOSTS", "localhost").split(","), logging: false
  use Rack::Protection::HttpOrigin

  format :json

  get "/" do
    { grape: Grape::VERSION }
  end
end
