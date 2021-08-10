# == Schema Information
#
# Table name: teams
#
#  id              :bigint           not null, primary key
#  feature_limited :boolean          default(FALSE)
#  group_type      :string
#  name            :string           not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  creator_id      :bigint
#
# Indexes
#
#  index_teams_on_creator_id  (creator_id)
#
# Foreign Keys
#
#  fk_rails_...  (creator_id => users.id)
#
require 'rails_helper'

RSpec.describe Team, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
