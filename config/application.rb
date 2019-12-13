require_relative 'boot'

require 'rails/all'

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module Wasabi
  class Application < Rails::Application
    config.load_defaults 6.0
    config.filter_parameters << :password

    config.autoload_paths += %W(
      #{config.root}/lib
      #{config.root}/config/routes
    )
  end
end
