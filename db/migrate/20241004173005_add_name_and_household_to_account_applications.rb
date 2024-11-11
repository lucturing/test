class AddNameAndHouseholdToAccountApplications < ActiveRecord::Migration[7.0]
  def change
    add_column :account_applications, :new_team_name, :string
    add_column :account_applications, :new_household_id, :integer
  end
end
