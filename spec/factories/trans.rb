# == Schema Information
#
# Table name: trans
#
#  id              :bigint           not null, primary key
#  activity_type   :string
#  amount_in_cents :integer          not null
#  description     :string
#  name            :string           not null
#  occurred_at     :datetime
#  pending         :boolean          default(FALSE)
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  account_id      :integer          not null
#  gal_id          :string           not null
#
# Indexes
#
#  index_trans_on_account_id   (account_id)
#  index_trans_on_gal_id       (gal_id) UNIQUE
#  index_trans_on_occurred_at  (occurred_at)
#  index_trans_on_pending      (pending)
#

FactoryBot.define do
  sequence :gal_id do |n|
    "AD-#{n}"
  end

  factory :tran do
    account { create(:account) }
    gal_id
    provider_timestamp { Time.now.utc }
    activity_type { "AD" }
    amount_in_cents { rand(150..100000) }
    name { Faker::Company.name }
    description { 'money moves!' }

    after(:build) do |t|
      t.settle_amount_in_cents = t.amount_in_cents
      t.billing_amount_in_cents = t.settle_amount_in_cents
    end

    factory :pending_tran do
      authorized_at { 12.hours.ago }
      posted_at { nil }
    end

    factory :posted_tran do
      authorized_at { 12.hours.ago }
      posted_at { Time.now.utc }
    end
  end
end
