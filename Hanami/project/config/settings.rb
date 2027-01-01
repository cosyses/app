# frozen_string_literal: true

module Main
  class Settings < Hanami::Settings
    # Define your app settings here, for example:
    #
    # setting :my_flag, default: false, constructor: Types::Params::Bool

    # Host names the application answers to, separated by comma
    setting :app_hosts, default: "localhost", constructor: Types::String
  end
end
