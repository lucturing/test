module Canary
  module Escalations
    class Slack
      class << self
        def client
          @client ||= SlackNotifier
        end

        def is_production?
          ENV['SERVER_ENV'] == 'production'
        end

        def enabled?
          ENV.fetch('ENABLE_SLACK', 'false') == 'true'
        end

        def notify(message, channel:)
          return true unless enabled?

          msg = "#{message} - *#{ENV['SERVER_ENV'].capitalize}*"
          begin
            connection(channel: channel).post('', { text: msg }.to_json)
          rescue Exception => e # never let this block things
            true
          end
        end

        def connection(channel:)
          return :eng unless is_production?
          case channel
          when :eng
            return engineering_connection
          when :canary
            return canary_connection
          when :user_activity
            return user_activity_connection
          when :cx
            return cx_connection
          end
        end

        def user_activity_connection
          Faraday.new(url: ENV.fetch('SLACK_USER_WEBHOOK_URL', '')) do |conn|
            conn.adapter Faraday.default_adapter
          end
        end

        def cx_connection
          Faraday.new(url: ENV.fetch('SLACK_BOT_WEBHOOK_URL', '')) do |conn|
            conn.adapter Faraday.default_adapter
          end
        end

        def engineering_connection
          Faraday.new(url: ENV.fetch('SLACK_ENG_WEBHOOK_URL', '')) do |conn|
            conn.adapter Faraday.default_adapter
          end
        end

        def canary_connection
          Faraday.new(url: ENV.fetch('SLACK_CANARY_WEBHOOK_URL', '')) do |conn|
            conn.adapter Faraday.default_adapter
          end
        end
      end
    end
  end
end
