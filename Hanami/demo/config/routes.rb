# frozen_string_literal: true

module Main
  class Routes < Hanami::Routes
    root to: "home.show"
    post "/notes", to: "notes.create"
  end
end
