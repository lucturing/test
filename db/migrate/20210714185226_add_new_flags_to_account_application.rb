class AddNewFlagsToAccountApplication < ActiveRecord::Migration[6.1]
  def change
    add_column :account_applications, :team_id, :integer
    add_column :account_applications, :skip_notifications, :boolean, default: false
  end
end
