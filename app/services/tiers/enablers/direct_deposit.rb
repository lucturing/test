module Tiers
  module Enablers
    class DirectDeposit
      attr_reader :obj, :opts

      def initialize(obj:, opts: {})
        @obj = obj
        @opts = OpenStruct.new(opts)
      end

      def tx
        @tx ||= obj.trans.find_by(id: opts.tran_id)
      end

      def process
        return unless obj.is_a?(Account) && tx.present?
        return if snapshot.dd_payroll

        begin
          update_snapshot
        rescue ActiveRecord::RecordNotUnique, PG::UniqueViolation
          @snapshot = nil
          update_snapshot
        end

        obj.bank_features.find_by(name: Bank::MRDC_FEATURE).enable!
        obj.bank_features.find_by(name: Bank::WIRES_FEATURE).enable!
      end

      def update_snapshot
        snapshot.update(
          dd_payroll: true,
          dd_payroll_set_at: Time.current,
          interest_rate: Account::DD_TIER_INTEREST_RATE
        )
      end

      def snapshot
        @snapshot ||=
          MonthlyAccountSnapshot.find_or_initialize_by(
            account: account,
            month: (tx.occurred_at + 1.month).month,
            year: (tx.occurred_at + 1.month).year
          )
      end
    end
  end
end
