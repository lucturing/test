class BuildTier2SubscriptionPlan < ActiveRecord::Migration[7.0]
  def change
    SubscriptionPlan.create!(
      name: 'Tier 2 Monthly',
      code: 'tier_2_monthly',
      frequency: 'monthly',
      amount_in_cents: 999,
      eligible_team_types: ['joint', 'individual'],
      active: true,
      team_limit: 1,
      free_trial_quantity: 1,
      ui_exposed: true,
      refund_proration_on_cancelation: false
    )
    SubscriptionPlan.create!(
      name: 'Tier 2 Yearly',
      code: 'tier_2_yearly',
      frequency: 'yearly',
      amount_in_cents: 8388,
      eligible_team_types: ['joint', 'individual'],
      active: true,
      team_limit: 1,
      free_trial_quantity: 1,
      ui_exposed: true,
      refund_proration_on_cancelation: true
    )
  end
end
