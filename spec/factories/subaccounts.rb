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
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  account_id               :integer          not null
#  archiver_id              :integer
#  creator_id               :integer          not null
#
# Indexes
#
#  index_goals_on_account_id    (account_id)
#  index_goals_on_completed_at  (completed_at)
#  index_goals_on_target_date   (target_date)
#

FactoryBot.define do
  factory :subaccount do
    purpose { 'custom' }
    emoji { ['😳', '👠', '🤯', '🌝', '🐝', '🧑‍🌾', '🧖', nil].sample }
    nickname { 'New Subaccount' }
    target_amount_in_cents { 10_000 }
    target_date { 1.year.from_now.to_date }
    association :creator, factory: :user
    association :account
    after(:build) do |g|
      g.update(account: g.creator.main_account) if g.account.blank?
      unless g.account.user_ids.present?
        g.account.update(
          users: [g.creator, create(:user, pfm_user: create(:pfm_user))]
        )
      end
    end

    factory :goal do
      transient { user_ids { [] } }

      subaccount_type { 'goal' }

      after(:build) do |g, evaluator|
        if evaluator.user_ids.present?
          user = User.find_by(id: evaluator.user_ids)
          g.update(account: user.main_account) if user&.main_account.present?
          g.account.update(user_ids: evaluator.user_ids)
        end
      end
    end
  end
end
