module Canary
  module Escalations
    class Slack
      def client
        @client ||= SlackNotifier
      end

      def send(message:)
        SlackNotifier.send(
          message,
          canary: ENV['SERVER_ENV'] == 'production', eng: true
        )
      end
    end
  end
end
