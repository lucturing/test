# == Schema Information
#
# Table name: account_teams
#
#  id           :bigint           not null, primary key
#  access_level :string           default("owner"), not null
#  created_at   :datetime
#  updated_at   :datetime
#  account_id   :bigint
#  team_id      :bigint
#
# Indexes
#
#  index_account_teams_on_account_id              (account_id)
#  index_account_teams_on_account_id_and_team_id  (account_id,team_id) UNIQUE
#  index_account_teams_on_team_id                 (team_id)
#
# Foreign Keys
#
#  fk_rails_...  (account_id => accounts.id)
#  fk_rails_...  (team_id => teams.id)
#
FactoryBot.define do
  factory :account_team do
    association(:team)
    association(:account)
  end
end
