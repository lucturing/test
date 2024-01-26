class AddMemberLimitToSubscription < ActiveRecord::Migration[7.0]
  def change
    add_column :subscription_plans, :account_limit, :integer, null: false, default: 1
    add_column :subscription_plans, :member_limit, :integer, null: false, default: 1
    # All existing Zeta+ plans should have a member & account limit of 4
    SubscriptionPlan.update_all(
      account_limit: 4,
      member_limit: 4
    )
  end
end
