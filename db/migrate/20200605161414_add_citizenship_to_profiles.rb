class AddCitizenshipToProfiles < ActiveRecord::Migration[6.0]
  def change
    add_column :profiles, :citizenship, :string
  end
end
