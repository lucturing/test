# == Schema Information
#
# Table name: cards
#
#  id                  :bigint           not null, primary key
#  activated_at        :datetime
#  expiry_date         :datetime
#  freeze_info         :jsonb            not null
#  last_transaction_at :datetime
#  number              :string           not null
#  pin_fail_count      :integer          default(0), not null
#  pin_fail_date       :datetime
#  security_code       :integer
#  status              :string           default("pending"), not null
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#  account_id          :integer          not null
#  galileo_id          :integer          not null
#
# Indexes
#
#  index_cards_on_account_id           (account_id)
#  index_cards_on_galileo_id           (galileo_id)
#  index_cards_on_last_transaction_at  (last_transaction_at)
#

FactoryBot.define do
  sequence :galileo_id do |n|
    "galileo-id-#{n}"
  end

  sequence :number do |n|
    "#{n}#{n}#{n}#{n}#{n}#{n}#{n}#{n}#{n}#{n}#{n}#{n}#{n}#{n}#{n}#{n}"
  end

  factory :card do
    account { create(:account) }
    galileo_id
    number
    expiry_date { 1.year.from_now }
  end
end
