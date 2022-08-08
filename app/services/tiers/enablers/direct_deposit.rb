module Tiers
  module Enablers
    class DirectDeposit
      FEATURES = [Bank::MRDC_FEATURE, Bank::WIRES_FEATURE]

      attr_reader :obj, :opts

      def initialize(obj:, opts: {})
        @obj = obj
        @opts = OpenStruct.new(opts)
      end

      def snapshot
        @snapshot ||=
          MonthlyAccountSnapshot.find_or_initialize_by(
            account: obj,
            month: (tx.occurred_at + 1.month).month,
            year: (tx.occurred_at + 1.month).year
          )
      end

      def process
        if ENV['SERVER_ENV'] == 'production'
          return true # disable for now
        end
        return unless obj.is_a?(Account) && tx.present?
        return if snapshot.dd_payroll

        begin
          update_snapshot
        rescue ActiveRecord::RecordNotUnique, PG::UniqueViolation
          @snapshot = nil
          update_snapshot
        end

        FEATURES.map do |feature|
          obj.bank_features.find_by(name: feature).enable!
        end
      end

      private

      def tx
        @tx ||= obj.trans.find_by(id: opts.tran_id)
      end

      def update_snapshot
        snapshot.update(
          dd_payroll: true,
          dd_payroll_set_at: Time.current,
          interest_rate: Account::DD_TIER_INTEREST_RATE
        )
      end
    end
  end
end
