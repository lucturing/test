class CreateSubscriptionPlans < ActiveRecord::Migration[7.0]
  def change
    create_table :subscription_plans do |t|
      t.string :name, null: false
      t.string :code, null: false
      t.integer :amount_in_cents, null: false
      t.string :frequency, null: false
      t.boolean :active, null: false, default: true
      t.integer :team_limit, null: false, default: 1
      t.integer :free_trial_quantity, null: false, default: 0
      t.string :free_trial_type, null: false, default: 'months'
      t.boolean :ui_exposed, null: false, default: false
      t.boolean :refund_proration_on_cancelation, null: false, default: false
      t.text :eligible_team_types, null: false, array: true, default: []

      t.timestamps
    end

    add_index :subscription_plans, :code
    add_index :subscription_plans, :active
    add_index :subscription_plans, :ui_exposed
    add_index :subscription_plans, :eligible_team_types, using: 'gin'
  end
end
