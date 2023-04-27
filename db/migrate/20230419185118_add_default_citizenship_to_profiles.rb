class AddDefaultCitizenshipToProfiles < ActiveRecord::Migration[6.1]
  def change
    change_column :profiles, :citizenship, :string, null: false, default: 'US'
  end
end
