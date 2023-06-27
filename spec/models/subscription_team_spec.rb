# == Schema Information
#
# Table name: subscription_teams
#
#  id              :bigint           not null, primary key
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  subscription_id :integer
#  team_id         :integer
#
# Indexes
#
#  index_subscription_teams_on_team_id_and_subscription_id  (team_id,subscription_id) UNIQUE
#
require 'rails_helper'

RSpec.describe SubscriptionTeam, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
