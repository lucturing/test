module Features
  module Enablers
    class PaycheckAutomation
      attr_reader :owner

      def initialize(owner:)
        @owner = owner
      end

      def process
        return false unless owner.is_a?(Team)
        Paycheck
          .where(account: owner.accounts)
          .deleted
          .update_all(activated_at: nil, deleted_at: nil)

        subscribe
      end

      def subscribe
        waitlist = Waitlist.find_by(name: 'automation_plus')
        feature = TeamFeature.find_by(name: 'paycheck_automation')

        ws = owner.waitlist_signups.find_by(waitlist: waitlist)
        plan_key =
          if ws && ws.metadata.has_key?('plan')
            "automation_plus_#{ws.metadata['plan']}_#{owner.accounts.last.account_type}"
          else
            "automation_plus_monthly_#{owner.accounts.last.account_type}"
          end

        plan = SubscriptionPlan.find_by(code: plan_key)
        bill_on = plan.calc_billing_start_date(Time.current)

        subscription =
          Subscription.create(
            billing_account: owner.accounts.open.last,
            subscription_plan: plan,
            amount_in_cents: plan.amount_in_cents,
            free_trial_ends_on: bill_on,
            first_billing_date: bill_on,
            status: 'active'
          )
        subscription.subscription_teams.create(team: owner)
      end
    end
  end
end
