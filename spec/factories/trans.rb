# == Schema Information
#
# Table name: trans
#
#  id                     :bigint           not null, primary key
#  activity_type          :string
#  amount_in_cents        :integer          not null
#  authorized_at          :datetime
#  billing_amount         :decimal(2, )
#  billing_currency_code  :integer
#  description            :string
#  gal_trans_code         :string
#  merchant_desc          :string
#  name                   :string           not null
#  posted_at              :datetime
#  provider_timestamp     :datetime
#  settle_amount          :decimal(2, )
#  settle_currency_code   :integer
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#  account_id             :integer          not null
#  external_trans_id      :string
#  gal_ach_transaction_id :bigint
#  gal_card_id            :integer
#  gal_merchant_id        :bigint
#  gal_original_auth_id   :bigint
#  gal_source_id          :string
#  gal_terminal_id        :bigint
#  provider_id            :string
#
# Indexes
#
#  index_trans_on_account_id  (account_id)
#  index_trans_on_posted_at   (posted_at)
#

FactoryBot.define do
  factory :tran do
    account_id { 1 }
    provider_id { "MyString" }
    provider_timestamp { "2020-01-10 11:26:52" }
    activity_type { "MyString" }
    posted_at { "2020-01-10 11:26:52" }
    authorized_at { "2020-01-10 11:26:52" }
    amount_in_cents { 1 }
    name { "MyString" }
    description { "MyString" }
    gal_source_id { "MyString" }
    gal_trans_code { "MyString" }
    gal_ach_transaction_id { 1 }
    gal_merchant_id { 1 }
    merchant_desc { "MyString" }
    gal_terminal_id { 1 }
    external_trans_id { "MyString" }
    gal_original_auth_id { 1 }
    gal_card_id { 1 }
    settle_amount { "9.99" }
    settle_currency_code { 1 }
    billing_amount { "9.99" }
    billing_currency_code { 1 }
  end
end
