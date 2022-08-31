class AddNotificationMetaToAccounts < ActiveRecord::Migration[6.1]
  def change
    add_column :accounts, :notification_meta, :jsonb, null: false, default: {}
  end
end
