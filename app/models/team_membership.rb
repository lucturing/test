# == Schema Information
#
# Table name: team_memberships
#
#  id      :bigint           not null, primary key
#  role    :string           not null
#  team_id :bigint
#  user_id :bigint
#
# Indexes
#
#  index_team_memberships_on_team_id              (team_id)
#  index_team_memberships_on_user_id              (user_id)
#  index_team_memberships_on_user_id_and_team_id  (user_id,team_id) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (team_id => teams.id)
#  fk_rails_...  (user_id => users.id)
#
class TeamMembership < ApplicationRecord
  attribute :role, :string, default: 'owner'

  belongs_to :team
  belongs_to :user
end
