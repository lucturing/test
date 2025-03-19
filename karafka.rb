# frozen_string_literal: true

class KarafkaApp < Karafka::App
  setup do |config|
    if ENV['SERVER_ENV'].in?(%w[development test])
      config.kafka = { 'bootstrap.servers': ENV['KAFKA_URL'] }
      config.client_id = ENV['KAFKA_CLIENT_ID']
    else
      config.kafka = {
        'bootstrap.servers': ENV['HOOK_KAFKA_URL'].gsub('kafka+ssl://', ''),
        'security.protocol': 'ssl',
        'ssl.endpoint.identification.algorithm': 'none',
        'client.id': ENV['HOOK_KAFKA_CLIENT_ID'],
        'ssl.certificate.pem': ENV['HOOK_KAFKA_CLIENT_CERT'],
        'ssl.key.pem': ENV['HOOK_KAFKA_CLIENT_CERT_KEY'],
        'ssl.ca.pem': ENV['HOOK_KAFKA_TRUSTED_CERT']
      }

      # config.consumer_mapper = CustomConsumerMapper.new
      config.consumer_mapper = ->(rgn) { "#{ENV['HOOK_KAFKA_PREFIX']}#{rgn}" }
    end

    # Recreate consumers with each batch. This will allow Rails code reload to work in the
    # development mode. Otherwise Karafka process would not be aware of code changes
    config.consumer_persistence = !Rails.env.development?
  end

  # Comment out this part if you are not using instrumentation and/or you are not
  # interested in logging events for certain environments. Since instrumentation
  # notifications add extra boilerplate, if you want to achieve max performance,
  # listen to only what you really need for given environment.
  Karafka.monitor.subscribe(Karafka::Instrumentation::LoggerListener.new)

  # Karafka.monitor.subscribe(Karafka::Instrumentation::ProctitleListener.new)

  routes.draw do
    # Uncomment this if you use Karafka with ActiveJob
    # You ned to define the topic per each queue name you use
    # active_job_topic :default

    topic "#{ENV['HOOK_KAFKA_PREFIX']}test" do
      consumer TestConsumer
    end

    topic "#{ENV['HOOK_KAFKA_PREFIX']}tp" do
      consumer TpConsumer
    end

    topic "#{ENV['HOOK_KAFKA_PREFIX']}plaid" do
      consumer PlaidConsumer
    end

    topic "#{ENV['HOOK_KAFKA_PREFIX']}alloy" do
      consumer AlloyConsumer
    end
  end
end
