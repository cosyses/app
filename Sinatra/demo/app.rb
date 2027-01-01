require "sinatra/base"
require_relative "notes"

class App < Sinatra::Base
  configure :development do
    require "sinatra/reloader"
    register Sinatra::Reloader
  end

  # Requests for other host names are refused
  set :host_authorization, permitted_hosts: ENV.fetch("APP_HOSTS", "localhost").split(",")
  # Forms sent by pages of other sites as well, by default Sinatra would only drop the session
  set :protection, reaction: :deny
  set :notes, Notes.new(ENV.fetch("DATABASE_URL", "sqlite://app.db"))
  set :erb, escape_html: true

  get "/" do
    notes = settings.notes
    erb :index, locals: { framework: "Sinatra", version: Sinatra::VERSION, database: notes.database_name, notes: notes.latest }
  end

  post "/notes" do
    halt 422, "A note has 1 to 200 characters." unless settings.notes.add(params["text"])
    redirect "/", 303
  end
end
