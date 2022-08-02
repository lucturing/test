module Tiers
  module Qualifiers
    class DirectDeposit
      DD_TIER_MINIMUM_IN_CENTS = 1000_00

      attr_reader :obj, :opts

      def initialize(obj:, opts: {})
        @obj = obj
        @opts = OpenStruct.new(opts)
      end

      def tx
        @tx ||= obj.trans.find_by(id: opts.tran_id)
      end

      def qualifies?(
        range_start: tx.occurred_at.beginning_of_month,
        range_end: tx.occurred_at.end_of_month
      )
        return false unless tx

        # fresh db query to make sure we include all tx on the account
        Tran
          .direct_deposit
          .credit
          .where(account: obj, occurred_at: range_start..range_end)
          .sum(:amount_in_cents) >= DD_TIER_MINIMUM_IN_CENTS
      end
    end
  end
end
