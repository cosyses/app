
# With HTTPS in front of the application (PHX_HTTPS=yes in .env, read when the project is compiled), requests with HTTP
# are redirected
if System.get_env("PHX_HTTPS") == "yes" do
  config :app, AppWeb.Endpoint, force_ssl: [rewrite_on: [:x_forwarded_proto]]
end
