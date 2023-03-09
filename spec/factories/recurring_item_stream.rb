# == Schema Information
#
# Table name: plaid_recurring_streams
#
#  id                                 :bigint           not null, primary key
#  average_amount_in_cents            :integer
#  category                           :text             default([]), not null, is an Array
#  description                        :string           not null
#  first_date                         :date
#  frequency                          :string
#  is_active                          :boolean          default(TRUE), not null
#  last_amount_in_cents               :integer
#  last_date                          :date
#  merchant_name                      :string           not null
#  personal_finance_detailed_category :string
#  personal_finance_primary_category  :string
#  source_type                        :string           not null
#  status                             :string
#  transaction_ids                    :text             default([]), not null, is an Array
#  created_at                         :datetime         not null
#  updated_at                         :datetime         not null
#  account_id                         :string
#  category_id                        :integer
#  source_id                          :integer          not null
#  stream_id                          :string           not null
#
# Indexes
#
#  index_plaid_recurring_streams_on_source_type_and_source_id  (source_type,source_id)
#  index_plaid_recurring_streams_on_stream_id                  (stream_id) UNIQUE
#
FactoryBot.define do
  factory :recurring_item_stream do
    source_type { 'MyString' }
    source_id { 1 }
    account_id { 'MyString' }
    stream_id { 'MyString' }
    category { 'MyText' }
    category_id { 1 }
    description { 'MyString' }
    merchant_name { 'MyString' }
    first_date { '2023-03-08' }
    last_date { '2023-03-08' }
    frequency { 'MyString' }
    transaction_ids { 'MyText' }
    average_amount_in_cents { 1 }
    last_amount_in_cents { 1 }
    is_active { false }
    status { 'MyString' }
    personal_finance_primary_category { 'MyString' }
    personal_finance_detailed_category { 'MyString' }
  end
end
