class AddTeamIdToReferralLink < ActiveRecord::Migration[6.1]
  def change
    add_column :referral_links, :team_id, :integer
    add_index :referral_links, [:owner_id, :team_id], unique: true, where: "team_id IS NOT NULL"
  end
end
