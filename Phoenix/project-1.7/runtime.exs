
# The port of .env also in development, instead of the one in config/dev.exs
if config_env() == :dev and System.get_env("PORT") do
  config :app, AppWeb.Endpoint, http: [port: String.to_integer(System.get_env("PORT"))]
end
