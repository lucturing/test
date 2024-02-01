# == Schema Information
#
# Table name: households
#
#  id         :bigint           not null, primary key
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
FactoryBot.define do
  factory :household do
    transient { skip_adding_members_to_household { false } }

    after(:create) do |h, evaluator|
      unless h.team_members.reload.count <= 0 ||
               evaluator.skip_adding_members_to_household
        h.assign_roles_to_team_members
      end
    end
  end
end
