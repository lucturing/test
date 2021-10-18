class AddTrackingFieldsToAccountApplications < ActiveRecord::Migration[6.1]
  def change
    add_column :account_applications, :original_status, :string
    add_column :account_applications, :final_decisioned_at, :datetime
    add_index :account_applications, :original_status
  end
end
