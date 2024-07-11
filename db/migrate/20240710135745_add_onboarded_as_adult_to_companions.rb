class AddOnboardedAsAdultToCompanions < ActiveRecord::Migration[7.0]
  def change
    add_column :companions, :onboarded_as_adult, :boolean, null: false, default: false
  end
end
