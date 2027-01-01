# frozen_string_literal: true

module Main
  module Repos
    class NoteRepo < Main::DB::Repo
      def latest
        notes.order { id.desc }.limit(20).to_a
      end

      def create(text)
        notes.changeset(:create, text: text).commit
      end

      def database_name
        notes.dataset.db.database_type == :postgres ? "PostgreSQL" : "SQLite"
      end
    end
  end
end
