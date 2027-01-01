require "grape"
require "rack/protection"
require "tilt"
require "tilt/erubi"
require_relative "notes"

class App < Grape::API
  NOTES = Notes.new(ENV.fetch("DATABASE_URL", "sqlite://app.db"))

  # Requests for other host names are refused, and forms sent by pages of other sites
  use Rack::Protection::HostAuthorization, permitted_hosts: ENV.fetch("APP_HOSTS", "localhost").split(","), logging: false
  use Rack::Protection::HttpOrigin

  content_type :json, "application/json"
  content_type :html, "text/html; charset=utf-8"
  formatter :html, ->(content, _env) { content }
  error_formatter :html, ->(message, *) { message }
  default_format :json

  rescue_from Grape::Exceptions::ValidationErrors do
    error!("A note has 1 to 200 characters.", 422)
  end

  helpers do
    params :note do
      requires :text, type: String, coerce_with: ->(text) { text.to_s.strip }, allow_blank: false, length: { max: 200 }
    end
  end

  # The start page, Grape itself has no templates
  get "/" do
    env[Grape::Env::API_FORMAT] = :html
    content_type "text/html; charset=utf-8"
    page = Tilt::ErubiTemplate.new("views/index.erb", escape_html: true)
    page.render(self, framework: "Grape", version: Grape::VERSION, database: NOTES.database_name, notes: NOTES.latest)
  end

  params { use :note }
  post "notes" do
    NOTES.add(params[:text])
    redirect "/"
    status 303
  end

  namespace :api do
    desc "The latest 20 notes"
    get "notes" do
      NOTES.latest
    end

    desc "Adds a note"
    params { use :note }
    post "notes" do
      NOTES.add(params[:text])
      body false
      status 201
    end
  end
end
