# == Schema Information
#
# Table name: recurring_transfers
#
#  id              :bigint           not null, primary key
#  amount_in_cents :integer          not null
#  day_one         :integer
#  day_two         :integer
#  deleted_at      :datetime
#  frequency       :string           not null
#  from_type       :string           not null
#  limit_type      :string
#  month_one       :integer
#  month_two       :integer
#  provider        :string
#  starts_at       :datetime         not null
#  to_type         :string           not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  account_id      :integer
#  creator_id      :integer          not null
#  deleted_by_id   :integer
#  from_id         :integer          not null
#  to_id           :integer          not null
#
# Indexes
#
#  index_recurring_transfers_on_account_id             (account_id)
#  index_recurring_transfers_on_creator_id             (creator_id)
#  index_recurring_transfers_on_frequency              (frequency)
#  index_recurring_transfers_on_from_id_and_from_type  (from_id,from_type)
#  index_recurring_transfers_on_provider               (provider)
#  index_recurring_transfers_on_to_id_and_to_type      (to_id,to_type)
#

FactoryBot.define do
  factory :recurring_transfer do
    transient do
      skip_create_next_transfer { false }
    end
    frequency { 'monthly' }
    amount_in_cents { 10_000 }
    from { create(:counterparty) }
    to { create(:account) }
    day_one { 1 }
    month_one { 1 }
    creator { create(:user) }
    trait :skip_create_next_transfer do
      skip_create_next_transfer { true }
    end
    before(:create) do |recurring_transfer, evaluator|
      if evaluator.skip_create_next_transfer
        recurring_transfer.define_singleton_method(:create_next_transfer) do
          nil
        end
      end
    end
  end
end
