module Tiers
  module Qualifiers
    class DirectDeposit
      DD_TIER_MINIMUM_IN_CENTS = 1000_00

      attr_reader :obj, :opts

      def initialize(obj:, opts: {})
        @obj = obj
        @opts = OpenStruct.new(opts)
      end

      def qualifies?
        Tran
          .direct_deposit
          .credit
          .where(account: obj, occurred_at: range_start..range_end)
          .sum(:amount_in_cents) >= DD_TIER_MINIMUM_IN_CENTS
      end

      private

      def range_start
        Date.parse("#{opts.year}-#{opts.month}-01").beginning_of_month
      end

      def range_end
        range_start.end_of_month
      end
    end
  end
end
