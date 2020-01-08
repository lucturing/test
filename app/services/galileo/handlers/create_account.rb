module Galileo
  module Handlers
    class CreateAccount
      attr_reader :data, :account, :card, :primary_account
      attr_accessor :application

      delegate :status_code, to: :data

      def initialize(data:, application:, primary_account: nil)
        @data = OpenStruct.new(data)
        @application = application
        @primary_account = primary_account
      end

      def process
        store_galileo_log
        if status_code.to_s.in?(['0', '407-11', '407-14', '407-15'])
          handle_success
        else
          handle_error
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
          cip: account_data['cip'],
          primary_account: primary_account # nil, or an object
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
        base = {
          response_status_code: status_code,
          response: data.status,
          response_timestamp: data.system_timestamp
        }
        ::SlackNotifier.send("An error occured for AccountApp ##{application.id} - #{status_code}", eng: true)
        if status_code == '-1' # application record failed to update or return. Contact Galileo
          base[:status] = 'error'
        elsif status_code == '2'
          base[:status] = 'error'
        elsif status_code == '407-05' # galileo error
          base[:status] = 'error'
        elsif status_code == '407-07' # primary account is invalid - an instant issue account is being used in the primary account field
          base[:status] = 'error'
        elsif status_code == '407-08' # secondary accounts cannot be added to secondary accounts
          base[:status] = 'error'
        elsif status_code == '407-09' # max num of secondary accounts exceeded
          base[:status] = 'error'
        elsif status_code == '407-10' # ID type 2 is required (SSN) for running CIP
          base[:status] = 'error'
        elsif status_code == '407-12' # app with the same id has already been submitted - duplicate SSNs used for enrollment
          base[:status] = 'duplicate'
        end

        application.update(base)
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
            'pmt_ref_no' => 'REDACTED'
          }) : {}
        )
      end
    end
  end
end