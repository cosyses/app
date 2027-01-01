
  # The oldest version of SQLite the application has to run with. Its package contains a newer one
  @impl true
  def min_sqlite_version do
    %Version{major: 3, minor: 40, patch: 0}
  end
end
