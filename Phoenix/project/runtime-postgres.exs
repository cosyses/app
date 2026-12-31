
# The database of .env also in development, instead of the one in config/dev.exs
if config_env() == :dev and System.get_env("DATABASE_URL") do
  config :app, App.Repo, url: System.get_env("DATABASE_URL")
end
