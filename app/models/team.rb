# == Schema Information
#
# Table name: teams
#
#  id         :bigint           not null, primary key
#  group_type :string
#  name       :string           not null
#  creator_id :bigint
#
# Indexes
#
#  index_teams_on_creator_id  (creator_id)
#
# Foreign Keys
#
#  fk_rails_...  (creator_id => users.id)
#
class Team < ApplicationRecord
  has_many :account_teams
  has_many :accounts, through: :account_teams

  has_many :team_memberships
  has_many :users, through: :team_memberships
end
