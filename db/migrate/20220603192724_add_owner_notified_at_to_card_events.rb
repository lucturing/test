class AddOwnerNotifiedAtToCardEvents < ActiveRecord::Migration[6.1]
  def change
    add_column :card_events, :owner_notified_at, :datetime
  end
end
