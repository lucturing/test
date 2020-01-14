# == Schema Information
#
# Table name: trans
#
#  id                      :bigint           not null, primary key
#  activity_type           :string
#  amount_in_cents         :integer          not null
#  authorized_at           :datetime
#  billing_amount_in_cents :integer
#  billing_currency_code   :integer
#  description             :string
#  gal_trans_code          :string
#  merchant_desc           :string
#  name                    :string           not null
#  posted_at               :datetime
#  provider_timestamp      :datetime
#  settle_amount_in_cents  :integer
#  settle_currency_code    :integer
#  created_at              :datetime         not null
#  updated_at              :datetime         not null
#  account_id              :integer          not null
#  external_trans_id       :string
#  gal_ach_transaction_id  :bigint
#  gal_card_id             :integer
#  gal_id                  :string           not null
#  gal_merchant_id         :bigint
#  gal_original_auth_id    :bigint
#  gal_source_id           :string
#  gal_terminal_id         :bigint
#  provider_id             :string
#
# Indexes
#
#  index_trans_on_account_id  (account_id)
#  index_trans_on_gal_id      (gal_id) UNIQUE
#  index_trans_on_posted_at   (posted_at)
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
