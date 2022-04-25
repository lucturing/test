class AddSyncTimestampsToLimitRestrictions < ActiveRecord::Migration[6.1]
  def change
    add_column :limit_restrictions, :amount_updated_at, :datetime
    add_column :limit_restrictions, :last_synced_at, :datetime
  end
end
