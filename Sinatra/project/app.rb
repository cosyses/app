require "json"
require "sinatra/base"

class App < Sinatra::Base
  configure :development do
    require "sinatra/reloader"
    register Sinatra::Reloader
  end

  # Requests for other host names are refused
  set :host_authorization, permitted_hosts: ENV.fetch("APP_HOSTS", "localhost").split(",")
  # Forms sent by pages of other sites as well, by default Sinatra would only drop the session
  set :protection, reaction: :deny

  get "/" do
    content_type :json
    JSON.generate(sinatra: Sinatra::VERSION)
  end
end
