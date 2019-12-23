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
    config.filter_parameters << :social_security_number
    config.filter_parameters << :account_number
    config.filter_parameters << :routing_number
    config.filter_parameters << :card_number
  end
end
