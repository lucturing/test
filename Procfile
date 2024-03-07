web: bundle exec puma -C config/puma.rb
worker: bundle exec sidekiq -c 5 -v -q chatbot,100 -q urgent,100 -q accountupdates,35 -q medium,25 -q low,5 -q ultralow,1 -q default,2
webpacker: ./bin/webpack-dev-server
clock: bundle exec clockwork config/clock.rb
karafka: bundle exec karafka server
release: ./bin/release_tasks