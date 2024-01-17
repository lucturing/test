# == Schema Information
#
# Table name: raw_card_events
#
#  id            :bigint           not null, primary key
#  raw_response  :jsonb
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#  card_event_id :bigint
#
# Indexes
#
#  index_raw_card_events_on_card_event_id  (card_event_id) UNIQUE
#
class RawCardEvent < ApplicationRecord
  belongs_to :card_event
  after_save :update_card_event, if: :saved_change_to_raw_response?

  def update_card_event
    card_event.touch_trace(force: true)
    card_event.update(
      token_reference_id: card_event.token_reference_id || token_reference_id,
      token_requestor_name:
        card_event.token_requestor_name || token_requestor_name,
      token_requestor_id: card_event.token_requestor_id || token_requestor_id,
      # this is likely going to be meaningless in the future as
      # it's a very narrow definition - it's "fee-chargeable foreign transaction"
      # rather than just "foreign transaction." Considering updating this to
      # be a more general "foreign transaction" flag.
      foreign_transaction: foreign_transaction?
    )
  end

  def ecommerce?
    raw_response&.dig(
      'networkdata',
      'transaction_metadata',
      'payment_channel'
    ) == 'ECOMMERCE'
  end

  def card_present?
    (
      raw_response&.dig('networkdata', 'pos', 'card_presence').presence ||
        raw_response&.dig('pos', 'card_presence')
    ).present?
  end

  def merchant_country_code
    raw_response&.dig('merchant', 'address', 'country')
  end

  def merchant_country
    ::CountryCode.find_by_code(merchant_country_code)
  end

  def card_acceptor_country_code
    raw_response&.dig('networkdata', 'card_acceptor', 'country_code')
      .presence || raw_response&.dig('card_acceptor', 'country_code')
  end

  def card_acceptor_country
    ::CountryCode.find_by_code(card_acceptor_country_code)
  end

  def foreign_merchant?
    (merchant_country&.non_usa? && card_acceptor_country&.non_usa?) == true
  end

  def fraud_risk_score
    raw_response&.dig(
      'networkdata',
      'fraud',
      'network',
      'transaction_risk_score'
    )
  end

  def token_requestor_name
    raw_response.dig(
      'networkdata',
      'digital_wallet_token',
      'token_service_provider',
      'token_requestor_name'
    )
  end

  def token_requestor_id
    raw_response.dig(
      'networkdata',
      'digital_wallet_token',
      'token_service_provider',
      'token_requestor_id'
    )
  end

  def token_reference_id
    raw_response.dig(
      'networkdata',
      'digital_wallet_token',
      'token_service_provider',
      'token_reference_id'
    )
  end

  def foreign_transaction?
    return false unless card_present?
    unless raw_response['message_type'].in?(
             [CardEvent::AUTH_CAPTURE, CardEvent::AUTH_CLEAR]
           )
      return false
    end
    return false unless raw_response['status'] == 'approved'

    foreign_merchant?
  end
end
