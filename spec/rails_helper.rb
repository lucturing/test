# require 'simplecov'
# SimpleCov.start do
#   add_filter 'spec/'
#   add_filter 'config/'

#   add_group 'Models', 'app/models'
#   add_group 'Controllers', 'app/controllers'
#   add_group 'Services', 'app/services'
#   add_group 'Jobs', 'app/jobs'
#   add_group 'Mutations', 'app/graphql/mutations'
#   add_group 'Resolvers', 'app/graphql/resolvers'
#   add_group 'Presenters', 'app/presenters'

#   enable_coverage :branch
# end

require 'spec_helper'
ENV['RAILS_ENV'] ||= 'test'

require File.expand_path('../config/environment', __dir__)

if Rails.env.production?
  abort('The Rails environment is running in production mode!')
end
require 'rspec/rails'
require 'factory_bot'
require 'graphql_helpers'
require 'test_prof/recipes/rspec/before_all'
require 'test_prof/recipes/rspec/let_it_be'
require 'test_prof/recipes/rspec/factory_default'

Dir["#{Rails.root}/spec/support/type_mutators/*.rb"].map { |f| require f }

require 'vcr'
VCR.configure do |config|
  config.cassette_library_dir = "#{Rails.root}/spec/fixtures/cassettes"
  config.hook_into :webmock
  config.configure_rspec_metadata!
end

# begin
#   ActiveRecord::Migration.maintain_test_schema!
# rescue ActiveRecord::PendingMigrationError => e
#   puts e.to_s.strip
#   exit 1
# end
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
    DatabaseCleaner.clean_with(:truncation, except: %w[ar_internal_metadata])
  end

  config.around(:each) do |example|
    RedisClassy.redis.flushdb
    DatabaseCleaner.cleaning { example.run }
  end

  config.before(:all) { |example| DatabaseCleaner.start }

  config.after(:all) { DatabaseCleaner.clean }

  config.infer_spec_type_from_file_location!

  config.filter_rails_from_backtrace!
end

Shoulda::Matchers.configure do |config|
  config.integrate do |with|
    with.test_framework :rspec
    with.library :rails
  end
end

TestProf::LetItBe.configure do |config|
  config.default_modifiers[:reload] = true
end
TestProf::BeforeAll.configure do |config|
  config.after(:begin) { PfmBase.connection.begin_transaction(joinable: false) }
  config.before(:rollback) { PfmBase.connection.rollback_transaction }
end
TestProf::FactoryDefault.configure { |config| config.preserve_traits = true }
