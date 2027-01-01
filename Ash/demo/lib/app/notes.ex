defmodule App.Notes do
  @moduledoc """
  The notes of the start page.
  """
  use Ash.Domain, otp_app: :app

  resources do
    resource App.Notes.Note do
      define :latest
      define :add, args: [:text]
    end
  end
end
