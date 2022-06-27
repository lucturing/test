# == Schema Information
#
# Table name: subaccounts
#
#  id                           :bigint           not null, primary key
#  archived_at                  :datetime
#  autosave_after_completed     :boolean          default(FALSE)
#  balance_in_cents             :integer          default(0)
#  balance_in_cents_at_close    :integer
#  completed_at                 :datetime
#  emoji                        :string
#  funded_full_at               :datetime
#  funded_half_at               :datetime
#  funded_quarter_at            :datetime
#  funded_three_quarters_at     :datetime
#  nickname                     :string           not null
#  positions                    :jsonb            not null
#  purpose                      :string           not null
#  skip_milestone_notifications :boolean          default(FALSE)
#  soft_archived_at             :datetime
#  target_amount_in_cents       :integer
#  target_date                  :date
#  type                         :string
#  created_at                   :datetime         not null
#  updated_at                   :datetime         not null
#  account_id                   :integer          not null
#  archiver_id                  :integer
#  bill_id                      :bigint
#  creator_id                   :integer          not null
#
# Indexes
#
#  index_subaccounts_on_account_id        (account_id)
#  index_subaccounts_on_archived_at       (archived_at)
#  index_subaccounts_on_bill_id           (bill_id)
#  index_subaccounts_on_completed_at      (completed_at)
#  index_subaccounts_on_soft_archived_at  (soft_archived_at)
#  index_subaccounts_on_target_date       (target_date)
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
      unless g.account.blank? || g.account.user_ids.present?
        g.account.update(
          users: [g.creator, create(:user, pfm_user: create(:pfm_user))]
        )
      end
    end

    factory :goal, class: 'Goal' do
      transient { user_ids { [] } }
      nickname { 'New Goal' }

      after(:build) do |g, evaluator|
        if evaluator.user_ids.present?
          user = User.find_by(id: evaluator.user_ids)
          g.update(account: user.main_account) if user&.main_account.present?
          g.account.update(user_ids: evaluator.user_ids)
        end
      end
    end

    factory :bill_reserve, class: 'BillReserve' do
      purpose { BillReserve::PURPOSE }
      nickname { 'A Bill' }
      association(:bill)
    end
  end
end
