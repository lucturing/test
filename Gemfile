source 'https://rubygems.org'
git_source(:github) { |repo| "https://github.com/#{repo}.git" }

ruby '2.6.6'

gem 'dotenv-rails', groups: %i[development test]
gem 'rails', '~> 6.1.4.1'
gem 'apollo_upload_server'
gem 'aws-sdk-s3'
gem 'bootsnap', '>= 1.4.2', require: false
gem 'bcrypt'
gem 'city-state'
gem 'clockwork'
gem 'dalli'
gem 'devise'
gem 'exponent-server-sdk'
gem 'factory_bot_rails'
gem 'facebookbusiness'
gem 'faker'
gem 'faraday'
gem 'fcm'
gem 'font-awesome-rails'
gem 'foundation_emails'
gem 'gibbon'
gem 'graphql'
gem 'graphiql-rails'
gem 'holidays'
gem 'inky-rb', require: 'inky'
gem 'lob'
gem 'lograge'
gem 'jaro_winkler'
gem 'jwt'
gem 'mailgun-ruby'
gem 'MailchimpMarketing'
gem 'mixpanel-ruby'
gem 'newrelic_rpm'
gem 'paper_trail'
gem 'plaid'
gem 'pg'
# Stylesheet inlining for email **
gem 'premailer-rails'
gem 'puma'
gem 'rack-cors'
gem 'redcarpet'
gem 'sass-rails'
gem 'sentry-raven'
gem 'sidekiq'
gem 'slim-rails'
gem 'strongbox'
gem 'timecop'
gem 'twilio-ruby'
gem 'us_bank_holidays'
gem 'webpacker', '~> 4.0'
gem 'wicked_pdf'
gem 'will_paginate'
gem 'redis-mutex'
gem 'store_base_sti_class'
gem 'mock_redis'
gem 'scenic', '>= 1.6.0'
# User agent string parsing
gem 'browser'

group :development, :test do
  gem 'annotate'
  gem 'better_errors'
  gem 'binding_of_caller'
  gem 'brakeman'
  gem 'bundle-audit'
  gem 'byebug'
  gem 'clockwork-test'  
  gem 'wkhtmltopdf-binary'
  gem 'foreman'
  gem 'terminal-notifier'
  gem 'terminal-notifier-guard'
  gem 'gruff'
  gem 'guard'
  gem 'guard-rspec'
  gem 'listen'
  gem 'pre-commit', require: false
  gem 'pry-byebug'
  gem 'pry-rails'
  gem 'rspec-rails'
  gem 'rubocop', require: false
  gem 'rubocop-rspec'
  gem 'shoulda-matchers'
  gem 'simplecov', require: false
  gem 'webmock'
  gem 'vcr'
end

group :test do
  gem 'database_cleaner'
  gem 'test-prof', '~> 1.0'
end

group :production do
  gem 'rack-timeout'
  gem 'wkhtmltopdf-heroku'
end
