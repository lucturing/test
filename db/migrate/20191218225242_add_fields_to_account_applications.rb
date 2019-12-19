class AddFieldsToAccountApplications < ActiveRecord::Migration[6.0]
  def change
    add_column :account_applications, :response_status_code, :string
    add_column :account_applications, :response, :string
    add_column :account_applications, :response_timestamp, :datetime
  end
end
