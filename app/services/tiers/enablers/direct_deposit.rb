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

      def current_snapshot
        @current_snapshot ||=
          MonthlyAccountSnapshot.find_or_initialize_by(
            account: obj,
            month: tx.occurred_at.month,
            year: tx.occurred_at.year
          )
      end

      def process
        return unless obj.is_a?(Account) && tx.present?
        return if obj.closed?
        return if snapshot.dd_payroll

        new_enablement = !current_snapshot.dd_payroll && !snapshot.dd_payroll

        begin
          update_snapshot
        rescue ActiveRecord::RecordNotUnique, PG::UniqueViolation
          @snapshot = nil
          update_snapshot
        end

        notify_owners if new_enablement

        enable_vip_referrals
        obj.update_card_limits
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
          interest_rate:
            obj.interest_eligible ? Account::DD_TIER_INTEREST_RATE : 0
        )
      end

      def enable_vip_referrals
        obj.owners.each do |owner|
          Referrals::Vip.new(user: owner, team: obj.team).enable
        end
      end

      def notify_owners
        return false if !obj.interest_eligible
        last_signal_id = obj.trans.credit.direct_deposit.last&.id
        return unless obj.team && last_signal_id

        obj.owners.map do |owner|
          ActivityEvent.create(
            user: owner,
            event: Activity::Vip::Enabled::EVENT,
            meta: {
              team_id: obj.team&.id,
              tran_id: last_signal_id
            }
          )
        end
      end
    end
  end
end
