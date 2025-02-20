# == Schema Information
#
# Table name: bills
#
#  id                              :bigint           not null, primary key
#  amount_basis                    :string
#  amount_in_cents                 :integer          not null
#  autopay                         :boolean          default(FALSE)
#  autopay_enabled_at              :datetime
#  cached_schedule                 :jsonb
#  category                        :string
#  day_one                         :integer          not null
#  day_two                         :integer
#  deleted_at                      :datetime
#  emoji                           :string           default("🦄"), not null
#  frequency                       :string           default("monthly"), not null
#  from_type                       :string
#  month_one                       :integer
#  month_two                       :integer
#  name                            :string           not null
#  notes                           :text
#  reserve_mode                    :string           default("smart"), not null
#  source_type                     :string
#  split_data                      :jsonb            not null
#  starts_on                       :date             not null
#  created_at                      :datetime         not null
#  updated_at                      :datetime         not null
#  account_id                      :integer          not null
#  bureau_vendor_id                :integer
#  counterparty_id                 :bigint
#  creator_id                      :integer          not null
#  deleter_id                      :integer
#  deprecated_bill_counterparty_id :integer
#  from_id                         :bigint
#  original_bill_id                :integer
#  source_id                       :integer
#
# Indexes
#
#  index_bills_on_account_id                 (account_id)
#  index_bills_on_autopay_enabled_at         (autopay_enabled_at)
#  index_bills_on_bureau_vendor_id           (bureau_vendor_id)
#  index_bills_on_cached_schedule            (cached_schedule) USING gin
#  index_bills_on_counterparty_id            (counterparty_id)
#  index_bills_on_deleted_at                 (deleted_at)
#  index_bills_on_from                       (from_type,from_id)
#  index_bills_on_source_id                  (source_id)
#  index_bills_on_source_type_and_source_id  (source_type,source_id)
#
FactoryBot.define do
  factory :bill do
    transient { payment_method { :ach } }
    association(:creator, :with_account, factory: :user)
    account { creator.accounts.first }
    starts_on { Date.current }
    name { Faker::Marketing.buzzwords.titleize }
    amount_in_cents { 100 }
    day_one { 1 }
    frequency { 'monthly' }
    emoji { %w[💚 🎶 👺 🤖 🤘 🩲 🧶].sample }

    trait :skip_payment_creation do
      after(:build) do |bp|
        bp.define_singleton_method(:create_upcoming_payments) { true }
      end
    end

    trait :weekly do
      day_one { Date.tomorrow.wday }
      frequency { 'weekly' }
      starts_on { Date.current }
    end

    trait :autopay do
      autopay { true }
      autopay_enabled_at { Time.current }
      counterparty do
        association :counterparty, payment_method, creator:
      end
      from { account }
    end

    trait :funded do
      reserve_mode { 'manual' }
      after(:create) do |bill|
        if bill.manual?
          catch_up_amount = bill.catch_up_amount_in_cents(target_date: bill.account.bill_reserve_window_end)
          bill.bill_reserve.update!(balance_in_cents: catch_up_amount)
        end
      end
    end
  end
end
