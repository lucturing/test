module Limits
  module Upserters
    class Base
      attr_reader :obj, :context

      def initialize(obj:, context: nil)
        @obj = obj
        @context = context
      end

      def update(limit_restriction)
        reversion_operation = false
        if limit_restriction.overridden?
          if limit_restriction.should_revert?
            reversion_operation = true
          else
            return false
          end
        end

        amount =
          Limits::BankLimitFinder.amount_for(
            obj: limit_restriction.limited_object,
            limit_type: limit_restriction.limit_type,
            period: limit_restriction.period
          )
        return true if limit_restriction.amount_in_cents == amount

        notes =
          if reversion_operation
            "#{obj.class} reverting limit override"
          elsif obj.respond_to?(:risk_score)
            "#{obj.class} risk score updated to #{obj.risk_score}"
          else
            "#{obj.class} limit restriction updated to #{amount}"
          end

        Limits::RestrictionUpdater.new(
          limit_restriction: limit_restriction,
          amount_in_cents: amount,
          notes: notes,
          creator: Admin.system_account,
          process_on: Date.current
        ).process
      end

      def create(type, period)
        limit_amount =
          Limits::BankLimitFinder.amount_for(
            obj: obj,
            limit_type: type,
            period: period
          )

        begin
          lr =
            LimitRestriction.create(
              limited_object: obj,
              limit_type: type,
              amount_in_cents: limit_amount,
              period: period
            )
          if lr.persisted?
            SystemLog.create(
              context: 'info',
              event: "#{obj.class.to_s.downcase}_limit_restriction_setup",
              message:
                "Limit Restriction for #{type} for #{period} has been created",
              object: obj
            )
          else
            ErrorLog.create(
              location: "#{self.class.name}#process",
              message: 'LimitRestriction creation failed',
              data: {
                limited_object_class: obj.class.name,
                limited_object_id: obj.id,
                period: period,
                limit_type: type,
                errors: lr.errors.full_messages
              },
              escalation: 'sre',
              source: obj
            )
          end
        rescue ActiveRecord::RecordNotUnique
          lre =
            LimitRestriction.find_by(
              limited_object: obj,
              limit_type: type,
              period: period
            )
          if lre
            update(lre)
          else
            ErrorLog.create(
              location: "#{self.class.name}#process",
              message: 'LimitRestriction creation failed',
              data: {
                limited_object_class: obj.class.name,
                limited_object_id: obj.id,
                period: period,
                limit_type: type
              },
              escalation: 'sre',
              source: obj
            )
          end
        end
      end
    end
  end
end
