defmodule App.Notes.Note do
  use Ash.Resource,
    otp_app: :app,
    domain: App.Notes,
    data_layer: AshPostgres.DataLayer

  postgres do
    table "notes"
    repo App.Repo
  end

  actions do
    defaults [:read]

    read :latest do
      prepare build(sort: [id: :desc], limit: 20)
    end

    create :add do
      accept [:text]
    end
  end

  attributes do
    integer_primary_key :id

    # Without surrounding spaces, and not empty
    attribute :text, :string do
      allow_nil? false
      public? true
      constraints max_length: 200
    end

    create_timestamp :inserted_at
  end
end
