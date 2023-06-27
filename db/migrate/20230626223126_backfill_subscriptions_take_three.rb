class BackfillSubscriptionsTakeThree < ActiveRecord::Migration[7.0]
  def change
    waitlist = Waitlist.find_by(name: 'automation_plus')
    feature = TeamFeature.find_by(name: 'paycheck_automation')
    return unless feature
    feature.enabled_teams.map do |team|
      ws = team.waitlist_signups.find_by(waitlist: waitlist)
      plan_key = if ws && ws.metadata.has_key?('plan')
        "automation_plus_#{ws.metadata['plan']}_#{team.accounts.last.account_type}"
      else
        "automation_plus_monthly_#{team.accounts.last.account_type}"
      end

      plan = SubscriptionPlan.find_by(code: plan_key)

      started_at = team.feature_accesses.find_by(feature: feature).created_at
      bill_on = plan.calc_billing_start_date(started_at)
      sub = Subscription.create!(
        billing_account: team.accounts.last,
        subscription_plan: plan,
        amount_in_cents: plan.amount_in_cents,
        free_trial_ends_on: bill_on,
        first_billing_date: bill_on,
        status: 'active'
      )
      sub.subscription_teams.create(team: team)
    end
  end
end
