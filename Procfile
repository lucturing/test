web: bundle exec puma -C config/puma.rb
worker: bundle exec sidekiq -c 5 -v -q chatbot,50 -q urgent,10 -q medium,5 -q low,1 -q default,2
webpacker: ./bin/webpack-dev-server
clock: bundle exec clockwork config/clock.rb
karafka: bundle exec karafka server
release: ./bin/release_tasks