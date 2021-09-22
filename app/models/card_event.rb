# == Schema Information
#
# Table name: card_events
#
#  id                  :bigint           not null, primary key
#  amount_in_cents     :integer          not null
#  currency            :string
#  external_created_at :datetime
#  external_updated_at :datetime
#  message_type        :string           not null
#  network             :string
#  processor           :string
#  status              :string           not null
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#  card_id             :bigint           not null
#  external_bank_id    :string
#  external_card_id    :string           not null
#  external_id         :string           not null
#  external_org_id     :string
#  merchant_id         :bigint           not null
#  trace_id            :string
#
# Indexes
#
#  index_card_events_on_card_id      (card_id)
#  index_card_events_on_external_id  (external_id) UNIQUE
#  index_card_events_on_merchant_id  (merchant_id)
#  index_card_events_on_trace_id     (trace_id)
#
class CardEvent < ApplicationRecord
  AUTO_CLEAR_EVENTS = ['auth-clear-request']

  has_many :trans
  belongs_to :merchant, optional: true
  belongs_to :card, optional: true

  def auto_clear?
    message_type.in?(AUTO_CLEAR_EVENTS)
  end
end
