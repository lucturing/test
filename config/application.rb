require_relative 'boot'

require 'rails/all'

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module Wasabi
  class Application < Rails::Application
    config.load_defaults 7.0

    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    # config.time_zone = "Central Time (US & Canada)"
    # config.eager_load_paths << Rails.root.join("extras")

    config.action_mailer.default_url_options = {
      host: ENV.fetch('WEB_HOST', 'card.askzeta.com'),
      protocol: 'https://'
    }

    config.middleware.insert_before 0, Rack::Cors do
      allow do
        if ENV['SERVER_ENV'] == 'production'
          origins /.askzeta.com/, /cx-gpt-production-c01377732340.herokuapp.com/
        elsif ENV['SERVER_ENV'] == 'preprod'
          origins /.askzeta.com/, /.netlify.app/, /localhost:\d/
        else
          origins '*'
        end
        resource '*',
                 headers: :any,
                 methods: %i[get patch put delete post options head],
                 credentials:
                   ENV['SERVER_ENV'] == 'production' ||
                     ENV['SERVER_ENV'] == 'preprod'
      end
    end
  end
end
