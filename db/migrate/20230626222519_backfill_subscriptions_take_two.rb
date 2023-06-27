class BackfillSubscriptionsTakeTwo < ActiveRecord::Migration[7.0]
  def change
    SubscriptionPlan.create!(
      name: 'Automation+',
      code: 'automation_plus_monthly_joint',
      frequency: 'monthly',
      amount_in_cents: 999,
      eligible_team_types: ['joint'],
      active: true,
      team_limit: 1,
      free_trial_quantity: 1,
      ui_exposed: false,
      refund_proration_on_cancelation: false
    )
    SubscriptionPlan.create!(
      name: 'Automation+',
      code: 'automation_plus_yearly_joint',
      frequency: 'yearly',
      amount_in_cents: 8388,
      eligible_team_types: ['joint'],
      active: true,
      team_limit: 1,
      free_trial_quantity: 1,
      ui_exposed: false,
      refund_proration_on_cancelation: true
    )
    SubscriptionPlan.create!(
      name: 'Automation+',
      code: 'automation_plus_monthly_individual',
      frequency: 'monthly',
      amount_in_cents: 499,
      eligible_team_types: ['individual'],
      active: true,
      team_limit: 1,
      free_trial_quantity: 1,
      ui_exposed: false,
      refund_proration_on_cancelation: false
    )
    SubscriptionPlan.create!(
      name: 'Automation+',
      code: 'automation_plus_yearly_individual',
      frequency: 'yearly',
      amount_in_cents: 4188,
      eligible_team_types: ['individual'],
      active: true,
      team_limit: 1,
      free_trial_quantity: 1,
      ui_exposed: false,
      refund_proration_on_cancelation: true
    )
    add_column :subscriptions, :subscription_plan_id, :integer, null: false
  end
end
