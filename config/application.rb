require_relative 'boot'

require 'rails/all'

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module Wasabi
  class Application < Rails::Application
    config.load_defaults 6.0
    config.filter_parameters << :password
    config.filter_parameters << :ssn
    config.filter_parameters << :tin
    config.filter_parameters << :social_security_number
    config.filter_parameters << :account_number
    config.filter_parameters << :routing_number
    config.filter_parameters << :card_number
    config.filter_parameters << :ccv
    config.filter_parameters << :pan
    config.filter_parameters << :expiration

    config.action_mailer.default_url_options = {
      host: ENV.fetch('WEB_HOST', 'card.askzeta.com'),
      protocol: 'https://'
    }

    config.autoload_paths += %W[#{config.root}/config/routes]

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
