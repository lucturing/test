# == Schema Information
#
# Table name: teams
#
#  id                     :bigint           not null, primary key
#  archived_at            :datetime
#  archiver_type          :string
#  feature_adoption_level :integer          default(0), not null
#  feature_limited        :boolean          default(FALSE)
#  name                   :string           not null
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#  archiver_id            :integer
#  creator_id             :bigint
#  household_id           :integer
#
# Indexes
#
#  index_teams_on_archived_at   (archived_at)
#  index_teams_on_creator_id    (creator_id)
#  index_teams_on_household_id  (household_id)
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
    association(:household, factory: :household)

    trait :without_household do
      household { nil }
    end

    after(:create) do |team|
      if team.accounts.present?
        team
          .accounts
          .map(&:users)
          .flatten
          .uniq
          .map { |user| team.team_memberships.create(user: user) }
      else
        team.team_memberships.create(user: team.creator)
      end
      team.reload
    end
  end
end
