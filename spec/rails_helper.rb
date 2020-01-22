require 'simplecov'
SimpleCov.start do
  add_filter "spec/"
  add_filter "config/"

  add_group "Models", 'app/models'
  add_group "Controllers", 'app/controllers'
  add_group "Jobs", 'app/jobs'
  add_group "Services", 'app/services'
  add_group "Queries", 'app/queries'
  add_group "GraphQL", 'app/graphql'
end

require 'spec_helper'
ENV['RAILS_ENV'] ||= 'test'

require File.expand_path('../config/environment', __dir__)

abort("The Rails environment is running in production mode!") if Rails.env.production?
require 'rspec/rails'
require 'factory_bot'
require 'graphql_helpers'

Dir["#{Rails.root}/spec/support/type_mutators/*.rb"].map do |f|
  require f
end

require 'vcr'
VCR.configure do |config|
  config.cassette_library_dir = "#{Rails.root}/spec/fixtures/cassettes"
  config.hook_into :webmock
  config.configure_rspec_metadata!
  # config.filter_sensitive_data('username') { ENV['GALILEO_USERNAME'] }
  # config.filter_sensitive_data('password') { ENV['GALILEO_PASSWORD'] }
end

begin
  ActiveRecord::Migration.maintain_test_schema!
rescue ActiveRecord::PendingMigrationError => e
  puts e.to_s.strip
  exit 1
end
RSpec.configure do |config|
  config.include Devise::Test::ControllerHelpers, type: :controller
  config.include FactoryBot::Syntax::Methods
  # Remove this line if you're not using ActiveRecord or ActiveRecord fixtures
  config.fixture_path = "#{::Rails.root}/spec/fixtures"
  # config.extend VCR::RSpec::Macros

  # If you're not using ActiveRecord, or you'd prefer not to run each of your
  # examples within a transaction, remove the following line or assign false
  # instead of true.
  config.use_transactional_fixtures = true

  config.before(:suite) do
    DatabaseCleaner.strategy = :transaction
    DatabaseCleaner.clean_with(:truncation, except: %w(ar_internal_metadata))
  end

  config.around(:each) do |example|
    DatabaseCleaner.cleaning do
      example.run
    end
  end

  config.before(:all) do |example|
    DatabaseCleaner.start
  end

  config.after(:all) do
    DatabaseCleaner.clean
  end

  config.infer_spec_type_from_file_location!

  config.filter_rails_from_backtrace!
end

Shoulda::Matchers.configure do |config|
  config.integrate do |with|
    with.test_framework :rspec
    with.library :rails
  end
end
