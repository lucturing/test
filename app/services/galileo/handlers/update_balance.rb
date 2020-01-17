module Galileo
  module Handlers
    class UpdateBalance
      attr_reader :account, :data

      def initialize(account:, data:)
        @account = account
        @data = data
      end

      def process
        binding.pry
        account.update(
          balance: d.balance,
          balance_without_pending: d.balance_without_pending,
          pending_adjustments: d.pending_adjustments,
          pending_billpay: d.pending_billpay,
          pending_purchase: d.pending_purchase
        )
      end
    end
  end
end