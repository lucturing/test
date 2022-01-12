class AddFundStatusToTeams < ActiveRecord::Migration[6.1]
  def change
    add_column :teams, :feature_adoption_level, :integer, null: false, default: 0
  end
end
