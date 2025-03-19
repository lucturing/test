require_relative 'boot'

require 'rails/all'

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module Wasabi
  class Application < Rails::Application
    config.load_defaults 7.0
    
    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.
    # config.autoload_lib(ignore: %w(assets tasks))

    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    # config.time_zone = "Central Time (US & Canada)"
    # config.eager_load_paths << Rails.root.join("extras")

    # 7.1 upgrade
    config.add_autoload_paths_to_load_path = false
    config.active_support.cache_format_version = 7.1

    config.action_mailer.default_url_options = {
      host: ENV.fetch('WEB_HOST', 'card.askzeta.com'),
      protocol: 'https://'
    }

    config.middleware.insert_before 0, Rack::Cors do
      allow do
        if ENV['SERVER_ENV'] == 'production'
          origins /.askzeta.com/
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
