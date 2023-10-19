class AddBalancePreferenceToTeamMembership < ActiveRecord::Migration[7.0]
  def change
    add_column :team_memberships, :balance_preference, :string, null: false, default: 'balance'
    TeamMembership.update_all(balance_preference: 'available_to_spend')
  end
end
