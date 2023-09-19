# == Schema Information
#
# Table name: digital_wallet_tokens
#
#  id                   :bigint           not null, primary key
#  api_response         :jsonb            not null
#  device_location      :string
#  device_name          :string
#  device_type          :string
#  external_created_at  :datetime
#  external_updated_at  :datetime
#  fulfillment          :jsonb            not null
#  network              :string
#  status               :string           not null
#  token_pan_last4      :string
#  token_requestor_name :string
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#  card_id              :bigint           not null
#  device_id            :string
#  external_id          :string           not null
#  pan_reference_id     :string
#  token_reference_id   :string
#  token_requestor_id   :string
#
# Indexes
#
#  index_digital_wallet_tokens_on_card_id               (card_id)
#  index_digital_wallet_tokens_on_card_id_and_status    (card_id,status)
#  index_digital_wallet_tokens_on_external_id           (external_id) UNIQUE
#  index_digital_wallet_tokens_on_token_requestor_name  (token_requestor_name)
#
class DigitalWalletToken < ApplicationRecord
  belongs_to :card
  has_one :user, through: :card

  scope :active, -> { where(status: 'active') }
  scope :ui_visible,
        -> { where(token_requestor_name: %w[android_pay apple_pay]) }

  def tp_data
    Vault::Client
      .new(context: card.bank_client)
      .digital_wallet_api
      .get_token(id: external_id)
  end

  def service
    if token_requestor_name == 'android_pay'
      'Google Pay'
    elsif token_requestor_name == 'apple_pay'
      'Apple Pay'
    else
      'Unknown'
    end
  end
end
