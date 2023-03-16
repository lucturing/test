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
    source { create(:counterparty, creator: create(:user)) }

    description { 'Recurring' }
    merchant_name { 'Recurring' }
    stream_id { SecureRandom.hex }
  end
end
