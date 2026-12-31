
# The links of an application without HTTPS in front of it (PHX_HTTPS=no in .env)
if config_env() == :prod and System.get_env("PHX_HTTPS") == "no" do
  config :app, AppWeb.Endpoint, url: [scheme: "http", port: 80]
end
