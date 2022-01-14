# == Schema Information
#
# Table name: teams
#
#  id                     :bigint           not null, primary key
#  archived_at            :datetime
#  archiver_type          :string
#  feature_adoption_level :integer          default(0), not null
#  feature_limited        :boolean          default(FALSE)
#  group_type             :string
#  name                   :string           not null
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#  archiver_id            :integer
#  creator_id             :bigint
#
# Indexes
#
#  index_teams_on_archived_at  (archived_at)
#  index_teams_on_creator_id   (creator_id)
#
# Foreign Keys
#
#  fk_rails_...  (creator_id => users.id)
#
FactoryBot.define do
  factory :team do
    name do
      "#{Faker::Games::DnD.alignment} #{Faker::Games::DnD.monster.pluralize}"
    end
    association(:creator, factory: :user)
    group_type { 'couple' }
  end
end
