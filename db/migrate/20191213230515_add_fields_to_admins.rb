class AddFieldsToAdmins < ActiveRecord::Migration[6.0]
  def change
    add_column :admins, :creator_id, :integer
    add_column :admins, :time_zone, :string
  end
end
