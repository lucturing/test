class AddForceBillingFieldsToSubscriptions < ActiveRecord::Migration[7.0]
  def change
    add_column :subscriptions, :original_first_billing_date, :date
    add_column :subscriptions, :original_free_trial_ends_on, :date
    add_column :subscriptions, :force_billed_at, :datetime
    add_column :subscriptions, :force_billed_by_user_id, :integer

    add_column :subscription_invoices, :original_date_of_billing, :date
  end
end
