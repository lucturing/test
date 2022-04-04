class AddTimestampsToProfilesAndUsers < ActiveRecord::Migration[6.1]
  def change
    add_column :profiles, :address_updated_at, :datetime
    add_column :users, :first_name_updated_at, :datetime
  end
end
