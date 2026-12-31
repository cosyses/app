defmodule App.Repo.Migrations.CreateNotes do
  use Ecto.Migration

  def change do
    create table(:notes) do
      add :text, :string, size: 200, null: false

      timestamps(type: :utc_datetime, updated_at: false)
    end
  end
end
