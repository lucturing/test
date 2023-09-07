class AddNewZetaplusPlansWithNoTrial < ActiveRecord::Migration[7.0]
  def change
    SubscriptionPlan.create!(
      name: 'Zeta+',
      code: 'tier_2_monthly_resub',
      amount_in_cents: 999,
      frequency: 'monthly',
      active: true,
      team_limit: 1,
      free_trial_quantity: 0,
      free_trial_type: 'days',
      ui_exposed: true,
      refund_proration_on_cancelation: false,
      eligible_team_types: ['joint', 'individual']
    )
    SubscriptionPlan.create!(
      name: 'Zeta+',
      code: 'tier_2_yearly_resub',
      amount_in_cents: 8388,
      frequency: 'yearly',
      active: true,
      team_limit: 1,
      free_trial_quantity: 0,
      free_trial_type: 'days',
      ui_exposed: true,
      refund_proration_on_cancelation: true,
      eligible_team_types: ['joint', 'individual']
    )
  end
end
