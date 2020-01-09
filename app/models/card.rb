# == Schema Information
#
# Table name: cards
#
#  id             :bigint           not null, primary key
#  activated_at   :datetime
#  expiry_date    :datetime
#  freeze_info    :jsonb            not null
#  number         :string           not null
#  pin_fail_count :integer          default(0), not null
#  pin_fail_date  :datetime
#  security_code  :integer
#  status         :string           default("pending"), not null
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  account_id     :integer          not null
#  galileo_id     :integer          not null
#
# Indexes
#
#  index_cards_on_account_id  (account_id)
#  index_cards_on_galileo_id  (galileo_id)
#

class Card < ApplicationRecord
  belongs_to :account
end
