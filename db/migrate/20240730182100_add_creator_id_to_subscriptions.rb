class AddCreatorIdToSubscriptions < ActiveRecord::Migration[7.0]
  def change
    add_column :subscriptions, :creator_id, :integer
  end
end
