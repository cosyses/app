require "rack/protection"
require "roda"
require_relative "notes"

class App < Roda
  # Requests for other host names are refused, and forms sent by pages of other sites
  use Rack::Protection::HostAuthorization, permitted_hosts: ENV.fetch("APP_HOSTS", "localhost").split(","), logging: false
  use Rack::Protection::HttpOrigin

  plugin :render, escape: true
  opts[:notes] = Notes.new(ENV.fetch("DATABASE_URL", "sqlite://app.db"))

  route do |r|
    notes = opts[:notes]

    r.root do
      render "index", locals: { framework: "Roda", version: Roda::RodaVersion, database: notes.database_name, notes: notes.latest }
    end

    r.post "notes" do
      unless notes.add(r.params["text"])
        response.status = 422
        next "A note has 1 to 200 characters."
      end
      r.redirect "/", 303
    end
  end
end
