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

      def qualifies?(range_start: nil, range_end: nil)
        s =
          if range_start
            range_start
          elsif tx
            tx.occurred_at.beginning_of_month
          else
            Time.current.beginning_of_month
          end

        e =
          if range_end
            range_end
          elsif tx
            tx.occurred_at.end_of_month
          else
            Time.current.end_of_month
          end

        # fresh db query to make sure we include all tx on the account
        Tran
          .direct_deposit
          .credit
          .where(account: obj, occurred_at: s..e)
          .sum(:amount_in_cents) >= DD_TIER_MINIMUM_IN_CENTS
      end
    end
  end
end
