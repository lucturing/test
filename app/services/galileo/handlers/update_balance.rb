module Galileo
  module Handlers
    class UpdateBalance
      attr_reader :account, :data

      def initialize(account:, data:)
        @account = account
        @data = data
      end

      def process
        account.update(
          balance: data.balance,
          balance_without_pending: data.balance_without_pending,
          pending_adjustments: data.pending_adjustments,
          pending_billpay: data.pending_billpay,
          pending_purchase: data.pending_purchase
        )
      end
    end
  end
end