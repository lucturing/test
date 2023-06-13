module PaycheckRules
  class Creator
    include TransferrableLookup
    include AutomationValidations

    attr_reader :paycheck, :disbursements, :creator, :errors

    def initialize(paycheck:, disbursements:, creator:)
      @creator = creator
      @paycheck = paycheck
      @disbursements = disbursements.map(&:to_h)
      @errors = []
      objectified_disbursements # hydrate state w/ lookups
    end

    def process
      unless creator.id.in?(paycheck.account.owners.pluck(:id))
        @errors << { creator_id: "Must be an owner of the paycheck's account" }
      end
      return false if errors.any?
      validate_limits
      return false if errors.any?

      unless paycheck_rule.save
        paycheck_rule
          .errors
          .messages
          .map do |attr, value|
            @errors << { field: attr.to_s, error: value.join(', ') }
          end
      end

      objectified_disbursements.map do |disb|
        paycheck_rule.automation_disbursements.create(
          target: disb[:to],
          amount_in_cents: disb[:amount_in_cents]
        )
      end

      paycheck_rule.persisted?
    end

    def paycheck_rule
      @paycheck_rule ||=
        PaycheckRule.new(
          paycheck: paycheck,
          paycheck_cycle: PaycheckRule::DEFAULT_PAYCHECK_CYCLE
        )
    end
  end
end
