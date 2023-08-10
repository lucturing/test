class AddHouseholdIdToSubscriptions < ActiveRecord::Migration[7.0]
  def change
    add_column :subscriptions, :subscriber_type, :string
    add_column :subscriptions, :subscriber_id, :integer
    add_index :subscriptions, [:subscriber_type, :subscriber_id]
  end
end
