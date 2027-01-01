# frozen_string_literal: true

ROM::SQL.migration do
  change do
    create_table :notes do
      primary_key :id
      String :text, size: 200, null: false
      Time :created_at, null: false, default: Sequel::CURRENT_TIMESTAMP
    end
  end
end
