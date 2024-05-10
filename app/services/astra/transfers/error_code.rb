module Astra
  module Transfers
    class ErrorCode
      RETRY_ERROR_MESSAGE =
        'There was an error with your debit card. Please get in touch with your bank and try again, or use a different debit card.'
          .freeze
      NSF_ERROR_MESSAGE =
        'Your debit card hit its usage limit. Check your card info, and try again later, or you can use a different debit card.'
          .freeze
      DEFAULT_ERROR_MESSAGE =
        'There was an error with your debit card. Please get in touch with your bank and try again, or use a different debit card.'
          .freeze

      RETRYABLE_ERROR_CODES = {
        '06' => 'Error',
        '57' => 'Transaction not permitted to cardholder',
        '62' => 'Restricted card',
        '46' => 'Reserved for ISO use: Account closed (card should be removed)',
        '54' => 'Expired Card',
        '91' => 'Card Issuer Unavailable'
      }.freeze

      NSF_ERROR_CODES = {
        '51' => 'Insufficient Funds',
        '65' => 'Exceeds Withdrawal',
        '82' => 'Count exceeds limit'
      }.freeze

      FRAUDY_ERROR_CODES = {
        '04' => 'Card Pickup',
        '43' => 'Stolen Card',
        '59' => 'Suspected Fraud',
        '78' => 'Customer not eligible for POS'
      }.freeze

      attr_reader :failure_reason

      def initialize(failure_reason:)
        @failure_reason = failure_reason
      end

      def message
        return '' unless error?
        return RETRY_ERROR_MESSAGE if retryable?
        return NSF_ERROR_MESSAGE if nsf?
        DEFAULT_ERROR_MESSAGE
      end

      def error?
        failure_reason.present?
      end

      def numeric_code
        @numeric_code ||= failure_reason.gsub(/^(\d+).+/, '\1')
      end

      def retryable?
        numeric_code.in? RETRYABLE_ERROR_CODES.keys
      end

      def nsf?
        numeric_code.in? NSF_ERROR_CODES.keys
      end

      def smells_fraudy?
        numeric_code.in? FRAUDY_ERROR_CODES.keys
      end
    end
  end
end
