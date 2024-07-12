module Transactions
  module Matchers
    class AstraTransfer
      attr_reader :data, :account
      def self.match?(data)
        # String begins with 'Astra*'
        /^Astra\*/.match?(data[:desc]) && data[:type] == 'deposit' &&
          data[:type_source] == 'card' && data[:amount]&.to_f&.positive?
      end

      def initialize(data:, account:)
        @data = data
        @account = account
      end

      def transfer
        # First Astra transfer for this account that
        # matches the amount and date and has not been
        # matched up to a transaction yet
        Transfer
          .where(to: [account, *account.subaccounts])
          .astra
          .processed
          .not_errored
          .not_canceled
          .order(created_at: :asc)
          .find_by(
            amount_in_cents: data[:amount].to_f * 100,
            process_on: Date.parse(data[:date]),
            transaction_appeared_at: nil
          )
      end
    end
  end
end
