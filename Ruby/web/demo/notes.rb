require "sequel"

# Keeps the notes in PostgreSQL, or in SQLite without a DATABASE_URL
class Notes
  def initialize(url)
    # Sequel calls the adapter postgres
    @database = Sequel.connect(url.sub(/\Apostgresql:/, "postgres:"), max_connections: 5)
    @database.create_table?(:note) do
      primary_key :id
      String :text, size: 200, null: false
      Time :created, null: false, default: Sequel::CURRENT_TIMESTAMP
    end
  end

  def database_name
    @database.database_type == :postgres ? "PostgreSQL" : "SQLite"
  end

  def latest
    @database[:note].reverse(:id).limit(20).all
  end

  def add(text)
    text = text.to_s.strip
    return false if text.empty? || text.length > 200

    @database[:note].insert(text: text)
    true
  end
end
