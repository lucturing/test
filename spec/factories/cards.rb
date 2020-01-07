# == Schema Information
#
# Table name: cards
#
#  id            :bigint           not null, primary key
#  activated_at  :datetime
#  expiry_date   :datetime
#  number        :string           not null
#  security_code :integer
#  status        :string           default("pending"), not null
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#  account_id    :integer          not null
#  galileo_id    :integer          not null
#
# Indexes
#
#  index_cards_on_account_id  (account_id)
#  index_cards_on_galileo_id  (galileo_id)
#

FactoryBot.define do
  factory :card do
    account_id { "" }
    galileo_id { "" }
    number { "MyString" }
    expiry_date { "2019-12-19 14:28:50" }
    security_code { "" }
  end
end
