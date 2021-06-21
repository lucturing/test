module Canary
  module Escalations
    class Sms
      def client
        @client ||= SlackNotifier
      end

      def operators
        @operators ||= ENV.fetch('CANARY_SMS_LIST', '4348566938').split(',')
      end

      def send(message:)
        operators.map do |operator|
          TwilioClient.send(to: operator, message: message)
        end
      end
    end
  end
end
