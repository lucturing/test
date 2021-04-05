# == Schema Information
#
# Table name: goals
#
#  id                       :bigint           not null, primary key
#  archived_at              :datetime
#  completed_at             :datetime
#  emoji                    :string
#  funded_full_at           :datetime
#  funded_half_at           :datetime
#  funded_quarter_at        :datetime
#  funded_three_quarters_at :datetime
#  goal_type                :string           not null
#  nickname                 :string           not null
#  target_amount_in_cents   :integer
#  target_date              :date
#  user_ids                 :text             default([]), not null, is an Array
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  archiver_id              :integer
#  creator_id               :integer          not null
#
# Indexes
#
#  index_goals_on_completed_at  (completed_at)
#  index_goals_on_target_date   (target_date)
#  index_goals_on_user_ids      (user_ids) USING gin
#

FactoryBot.define do
  factory :goal do
    goal_type { 'custom' }
    emoji { ['😳', '👠', '🤯', '🌝', '🐝', '🧑‍🌾', '🧖', nil].sample }
    nickname { 'New Goal' }
    target_amount_in_cents { 10_000 }
    target_date { 1.year.from_now.to_date }
    association :creator, factory: :user

    after(:build) do |g|
      unless g.user_ids.present?
        owners = [g.creator, create(:user, pfm_user: create(:pfm_user))]
        g.user_ids = owners.map(&:id)
      end
    end
  end
end
