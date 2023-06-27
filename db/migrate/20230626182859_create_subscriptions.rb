class CreateSubscriptions < ActiveRecord::Migration[7.0]
  def change
    create_table :subscriptions do |t|
      t.integer :billing_account_id
      t.integer :amount_in_cents
      t.date :free_trial_ends_on
      t.date :first_billing_date
      t.datetime :canceled_at
      t.string :canceler_type
      t.integer :canceler_id
      t.string :status
      t.string :cancelation_code
      t.date :deactivate_features_on
      t.datetime :deactivated_features_at

      t.timestamps
    end

    add_index :subscriptions, :billing_account_id
    add_index :subscriptions, :status
  end
end
