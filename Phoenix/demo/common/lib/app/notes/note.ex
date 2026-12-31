defmodule App.Notes.Note do
  use Ecto.Schema

  import Ecto.Changeset

  schema "notes" do
    field :text, :string

    timestamps(type: :utc_datetime, updated_at: false)
  end

  def changeset(note, attrs) do
    note
    |> cast(attrs, [:text])
    |> validate_required([:text])
    |> validate_length(:text, max: 200)
  end
end
