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
    end

    def process
      validate_disbursements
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

      notify_teammates if paycheck_rule.persisted?
      paycheck_rule.persisted?
    end

    def paycheck_rule
      @paycheck_rule ||=
        PaycheckRule.new(
          paycheck: paycheck,
          disbursements: disbursements,
          paycheck_cycle: PaycheckRule::DEFAULT_PAYCHECK_CYCLE
        )
    end

    def notify_teammates
      paycheck
        .account
        .team
        .members
        .map do |user|
          next if user.id == creator.id
          ActivityEvent.create(
            user: user,
            event: Activity::AutomationPlus::PaycheckRuleCreated::EVENT,
            meta: {
              async: true,
              paycheck_rule_id: paycheck_rule.id,
              team_id: paycheck.account.team.id
            }
          )
        end
    end
  end
end
