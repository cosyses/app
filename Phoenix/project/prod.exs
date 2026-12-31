
# Without HTTPS in front of the application (PHX_HTTPS=no in .env, read when the project is compiled), nothing could
# answer the requests that force_ssl redirects
if System.get_env("PHX_HTTPS") == "no" do
  config :app, AppWeb.Endpoint, force_ssl: false
end
