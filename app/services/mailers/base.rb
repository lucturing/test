require 'mandrill'

module Mailers
  class Base
    class << self
      def client
        @client ||= Mandrill::API.new ENV['MANDRILL_KEY']
      end

      def do_not_email_list
        []
      end

      def deliver_template(template_name:, content: nil, data:)
        receiver_emails = data[:to].map{|r| r[:email]}
        no_list = do_not_email_list

        if no_list - receiver_emails != no_list
          Rails.logger.debug("USER IS UNSUBSCRIBED")
          return false
        end

        if ENV['MANDRILL_KEY'].empty?
          Rails.logger.debug("Mandrill KEY not setup.  Unable to send template: #{template_name}")
          true
        else
          Rails.logger.debug("Sending Template: #{template_name}")

          if ENV['MAIL_CATCHALL'].present?
            recipients = data[:to]
            recipients.map do |recipient|
              recipient[:email] = ENV['MAIL_CATCHALL']
            end
            data[:to] = recipients
          end

          async = false
          ip_pool = ""
          begin
            client.messages.send_template template_name, content, data, async, ip_pool, Time.now
          rescue Mandrill::Error => e
            sleep(1)
            client.messages.send_template template_name, content, data, async, ip_pool, Time.now
          end
        end
      end
    end

    def deliver_template(template_name:, content: nil, data:)
      Mailers::Base.deliver_template(template_name: template_name, content: content, data: data)
    end
  end
end
