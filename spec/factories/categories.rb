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
#  relationship_id :integer
#  team_id         :integer
#
# Indexes
#
#  index_categories_on_custom                               (custom)
#  index_categories_on_grouping                             (grouping)
#  index_categories_on_name                                 (name)
#  index_categories_on_name_and_relationship_id             (name,relationship_id) UNIQUE
#  index_categories_on_relationship_id                      (relationship_id)
#  index_categories_on_relationship_id_and_frequently_used  (relationship_id,frequently_used)
#  index_categories_on_relationship_id_and_name             (relationship_id,name) UNIQUE
#  index_categories_on_team_id_and_name                     (team_id,name) UNIQUE
#
FactoryBot.define do
  factory :category do
    name { Faker::Name.first_name }
    hashtag { Hashtag.to_hashtag(name) }
    relationship { create(:relationship) }
    grouping { 'spend' }
    custom { false }
  end
end
