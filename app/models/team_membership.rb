# == Schema Information
#
# Table name: team_memberships
#
#  id                   :bigint           not null, primary key
#  push_balance_updates :boolean          default(FALSE), not null
#  push_new_charges     :boolean          default(FALSE), not null
#  push_partner_alerts  :boolean          default(FALSE), not null
#  role                 :string           not null
#  created_at           :datetime         default(Tue, 08 Nov 2022 22:42:35.000000000 UTC +00:00), not null
#  updated_at           :datetime         default(Tue, 08 Nov 2022 22:42:35.000000000 UTC +00:00), not null
#  team_id              :bigint
#  user_id              :bigint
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
