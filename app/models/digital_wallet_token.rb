# == Schema Information
#
# Table name: digital_wallet_tokens
#
#  id                     :bigint           not null, primary key
#  api_response           :jsonb            not null
#  card_owner_notified_at :datetime
#  device_location        :string
#  device_name            :string
#  device_type            :string
#  external_created_at    :datetime
#  external_updated_at    :datetime
#  fulfillment            :jsonb            not null
#  network                :string
#  status                 :string           not null
#  token_pan_last4        :string
#  token_requestor_name   :string
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#  card_id                :bigint           not null
#  device_id              :string
#  external_id            :string           not null
#  pan_reference_id       :string
#  token_reference_id     :string
#  token_requestor_id     :string
#
# Indexes
#
#  index_digital_wallet_tokens_on_card_id               (card_id)
#  index_digital_wallet_tokens_on_card_id_and_status    (card_id,status)
#  index_digital_wallet_tokens_on_external_id           (external_id) UNIQUE
#  index_digital_wallet_tokens_on_token_requestor_name  (token_requestor_name)
#
class DigitalWalletToken < ApplicationRecord
  WALLET_PROVIDER_NAMES = {
    'netflix' => 'Netflix',
    'samsung_pay' => 'Samsung Pay',
    'playstation_network' => 'PlayStation Network',
    'microsoft' => 'Microsoft',
    'amazon' => 'Amazon',
    'google pay se' => 'Google Pay', # apparently this is Google Pay in Sweden
    'spotify_usa' => 'Spotify',
    'android_pay' => 'Google Pay',
    'jensgetfit' => "Jen's Get Fit",
    'apple_pay' => 'Apple Pay'
  }.freeze

  ACTIVE = 'active'.freeze
  SUSPENDED = 'suspended'.freeze
  REQUEST_DECLINED = 'request_declined'.freeze
  REQUESTED = 'requested'.freeze
  TERMINATED = 'terminated'.freeze
  VALID_STATUSES = [ACTIVE, SUSPENDED, REQUEST_DECLINED, REQUESTED,
                    TERMINATED].freeze

  NOTIFIABLE_STATUSES = [ACTIVE, REQUEST_DECLINED].freeze

  belongs_to :card
  has_one :user, through: :card
  has_many :card_events,
           foreign_key: :token_reference_id,
           primary_key: :token_reference_id

  scope :active, -> { where(status: ACTIVE) }
  scope :suspended, -> { where(status: SUSPENDED) }
  scope :ui_visible,
        -> { where(token_requestor_name: %w[android_pay apple_pay]) }

  def active?
    status == ACTIVE
  end

  def declined?
    status == REQUEST_DECLINED
  end

  def tp_data
    vault_client.get_token(id: external_id)
  end

  def should_notify?
    return false if card_owner_notified_at?
    return false unless NOTIFIABLE_STATUSES.include?(status)

    # Exclude null/blank values and 'unknown' values
    token_requestor_name.present? && token_requestor_name != 'unknown'
  end

  def humanized_wallet_name
    WALLET_PROVIDER_NAMES[token_requestor_name] || token_requestor_name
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

  def vault_client
    @vault_client ||= Vault::Client.new(context: card.bank_client).digital_wallet_api
  end
end
