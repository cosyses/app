# Host names the application answers to (comma separated, in .env)
unless Rails.env.test?
  Rails.application.config.hosts.concat(ENV.fetch("APP_HOSTS", "").split(","))
end
