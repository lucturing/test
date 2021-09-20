# == Schema Information
#
# Table name: cards
#
#  id                   :bigint           not null, primary key
#  activated_at         :datetime
#  bank_client          :string           default("miser"), not null
#  color                :string
#  demo                 :boolean          default(FALSE), not null
#  first_transaction_at :datetime
#  fulfillment_status   :string
#  last_four            :string           not null
#  last_transaction_at  :datetime
#  modality             :string           default("physical"), not null
#  name                 :string
#  pin_is_set           :boolean          default(FALSE), not null
#  shipped_on           :date
#  status               :string           default("unactivated"), not null
#  terminated_at        :datetime
#  termination_reason   :string
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#  account_id           :integer          not null
#  card_product_id      :integer
#  tp_id                :string           not null
#  user_id              :integer          not null
#
# Indexes
#
#  index_cards_on_account_id           (account_id)
#  index_cards_on_activated_at         (activated_at)
#  index_cards_on_card_product_id      (card_product_id)
#  index_cards_on_demo                 (demo)
#  index_cards_on_last_transaction_at  (last_transaction_at)
#  index_cards_on_modality             (modality)
#  index_cards_on_status               (status)
#  index_cards_on_tp_id                (tp_id) UNIQUE
#  index_cards_on_user_id              (user_id)
#

class Card < ApplicationRecord
  COLORS = %w[B0E6F2 F1E08A FFB9AA]
  USER_EDITABLE_STATUS_CODES = %w[active suspended terminated]
  STATUS_CODES = %w[unactivated active suspended terminated]
  TERMINATION_REASONS = %w[damaged lost stolen other]
  DEFAULT_MODALITY = 'physical'

  AUTOMATED_CARD_LIMIT = 50_000 # $500

  belongs_to :account
  belongs_to :user
  belongs_to :card_product, optional: true

  delegate :vault_client, to: :account

  after_create :generate_limit_restriction
  after_save :instrument_account_update

  STATUS_CODES.map { |code| scope code.to_sym, -> { where(status: code) } }

  scope :not_demo, -> { where(demo: false) }

  scope :fbo, -> { where(bank_client: Vault::Client::TP_FBO_KEY) }
  scope :miser, -> { where(bank_client: Vault::Client::TP_MISER_KEY) }
  scope :not_canceled, -> { where.not(status: 'terminated') }

  scope :virtual, -> { where(modality: 'virtual') }
  scope :physical, -> { where(modality: 'physical') }

  before_create :set_color
  after_commit :instrument_update

  def activated?
    status == 'active'
  end

  def instrument_update
    Notifications::Event.instrument(
      Notifications::Event::ACCOUNT_UPDATED,
      id: account_id,
      user_id: user_id,
      card_updated?: true
    )
  end

  def set_color
    return if color.present? && color.in?(COLORS)
    self.color =
      COLORS[
        (
          user.cards.not_canceled.where(card_product_id: card_product_id).count
        ) % COLORS.length
      ]
  end

  def generate_limit_restriction
    return false unless bank_client == Vault::Client::TP_FBO_KEY
    creator =
      Limits::Creator.new(
        creator: Admin.system_account,
        params: {
          creator_notes: 'automated card limit',
          limited_object_type: self.class.name,
          limited_object_id: id,
          limit_type: 'card',
          period: 'day',
          amount_in_cents: AUTOMATED_CARD_LIMIT,
          activate_on: Time.current
        }
      )
    creator.create
  end

  def estimated_arrives_on
    shipped_on ? shipped_on + 7.days : created_at.to_date + 10.days
  end

  def instrument_account_update
    account.instrument_update
  end
end
