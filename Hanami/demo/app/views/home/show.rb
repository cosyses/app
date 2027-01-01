# frozen_string_literal: true

module Main
  module Views
    module Home
      class Show < Main::View
        include Deps["repos.note_repo"]

        expose(:notes) { note_repo.latest }
        expose(:database, decorate: false) { note_repo.database_name }
      end
    end
  end
end
