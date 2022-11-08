# == Schema Information
#
# Table name: categories
#
#  id              :bigint           not null, primary key
#  custom          :boolean          default(FALSE), not null
#  frequently_used :boolean          default(FALSE)
#  grouping        :string           default("spend"), not null
#  hashtag         :string           not null
#  name            :string           not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  team_id         :bigint
#
# Indexes
#
#  index_categories_on_custom            (custom)
#  index_categories_on_grouping          (grouping)
#  index_categories_on_name              (name)
#  index_categories_on_team_id           (team_id)
#  index_categories_on_team_id_and_name  (team_id,name) UNIQUE
#
require 'rails_helper'

RSpec.describe Category, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
