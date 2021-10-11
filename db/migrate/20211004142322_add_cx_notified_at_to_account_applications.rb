class AddCxNotifiedAtToAccountApplications < ActiveRecord::Migration[6.1]
  def change
    add_column :account_applications, :cx_notified_at, :datetime
  end
end
