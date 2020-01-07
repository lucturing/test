module Galileo
  module Handlers
    class CreateAccount
      attr_reader :data, :account, :card
      attr_accessor :application

      delegate :status_code, to: :data

      def initialize(data:, application:)
        @data = OpenStruct.new(data)
        @application = application
      end

      def process
        store_galileo_log
        if status_code.to_s == '0'
          handle_success
        elsif status_code.to_s.include?('407')
          handle_error
        elsif status_code.to_s == '2'
          Rails.logger.debug("Account creation error: Invalid Parameters")
          Rails.logger.debug(data.inspect)
        end
      end

      def handle_success
        account_data = OpenStruct.new(data.response_data['new_account'])
        @account = ::Account.create(
          user: application.user,
          account_application: application,
          galileo_account_number: account_data['galileo_account_number'],
          account_number: account_data['pmt_ref_no'],
          last_four: account_data['pmt_ref_no'].last(4),
          product: Product.find_by(external_id: account_data['product_id']),
          cip: account_data['cip']
        )

        application.update(
          status: 'success',
          response: data.status,
          response_timestamp: Time.now.utc
        )

        @card = ::Card.create(
          account: account,
          number: account_data['card_number'],
          expiry_date: account_data['expiry_date'],
          security_code: account_data['card_security_code'],
          galileo_id: account_data['card_id']
        )
        return account
      end

      def handle_error
        if status_code == '407-12'
          application.update(
            status: 'duplicate',
            response_status_code: status_code,
            response: data.status,
            response_timestamp: data.system_timestamp
          )
        end
      end

      def store_galileo_log
        GalileoApiLog.create(
          transaction_id: application.external_id,
          source: application,
          status: data.status,
          status_code: status_code,
          response_data: data.response_data.present? ? data.response_data.merge({
            'galileo_account_number' => 'REDACTED',
            'card_security_code' => 'REDACTED',
          }) : {}
        )
      end
    end
  end
end