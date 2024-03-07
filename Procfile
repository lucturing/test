web: bundle exec puma -C config/puma.rb
worker: bundle exec sidekiq -c 5 -v -q transfers,500 -q chatbot,100 -q urgent,100 -q accountupdates,5 -q medium,4 -q low,2 -q ultralow,1 -q default,2
webpacker: ./bin/webpack-dev-server
clock: bundle exec clockwork config/clock.rb
karafka: bundle exec karafka server
release: ./bin/release_tasks