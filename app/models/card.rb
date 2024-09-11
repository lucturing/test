# == Schema Information
#
# Table name: cards
#
#  id                        :bigint           not null, primary key
#  activated_at              :datetime
#  admin_frozen              :boolean          default(FALSE), not null
#  admin_frozen_at           :datetime
#  bank_client               :string           default("miser"), not null
#  cards_plus                :boolean          default(FALSE)
#  demo                      :boolean          default(FALSE), not null
#  expiration                :string
#  first_transaction_at      :datetime
#  fulfillment_status        :string
#  last_four                 :string           not null
#  last_transaction_at       :datetime
#  locked_by_account_at      :datetime
#  modality                  :string           default("physical"), not null
#  name                      :string
#  pin_is_set                :boolean          default(FALSE), not null
#  position                  :integer
#  replacement_requested_at  :datetime
#  shipped_on                :date
#  status                    :string           default("unactivated"), not null
#  template                  :string           default("standard"), not null
#  terminate_after_first_use :boolean          default(FALSE), not null
#  terminated_at             :datetime
#  termination_reason        :string
#  update_initial_limit_at   :datetime
#  updated_initial_limit_at  :datetime
#  created_at                :datetime         not null
#  updated_at                :datetime         not null
#  account_id                :integer          not null
#  card_product_id           :integer
#  companion_id              :integer
#  internal_counterparty_id  :bigint
#  tp_id                     :string           not null
#  user_id                   :integer          not null
#
# Indexes
#
#  index_cards_on_account_id           (account_id)
#  index_cards_on_activated_at         (activated_at)
#  index_cards_on_admin_frozen         (admin_frozen)
#  index_cards_on_card_product_id      (card_product_id)
#  index_cards_on_companion_id         (companion_id)
#  index_cards_on_demo                 (demo)
#  index_cards_on_last_transaction_at  (last_transaction_at)
#  index_cards_on_modality             (modality)
#  index_cards_on_status               (status)
#  index_cards_on_tp_id                (tp_id) UNIQUE
#  index_cards_on_user_id              (user_id)
#  limit_timestamps                    (update_initial_limit_at,updated_initial_limit_at)
#

class Card < ApplicationRecord
  # Weekly virtual card creation limits for non-paying & paying users
  VIRTUAL_ISSUANCE_LIMIT = ENV.fetch('VIRTUAL_ISSUANCE_LIMIT', 1).to_i
  VIRTUAL_ISSUANCE_SUBSCRIBER_LIMIT =
    ENV.fetch('VIRTUAL_ISSUANCE_SUBSCRIBER_LIMIT', 10).to_i
  VIRTUAL_COLORS = [
    { primary: 'B0E6F2', secondary: '6EDAF2' },
    { primary: 'F1E08A', secondary: 'F2D022' },
    { primary: 'FFB9AA', secondary: 'FEA28F' }
  ]
  PHYSICAL_COLORS = { primary: 'EBF7F1', secondary: '3FB579' }

  # Statuses
  UNACTIVATED = 'unactivated'
  ACTIVE = 'active'
  SUSPENDED = 'suspended'
  TERMINATED = 'terminated'

  # Termination/replacement reasons
  DAMAGED = 'damaged'
  LOST = 'lost'
  STOLEN = 'stolen'
  OTHER = 'other'
  REPLACED = 'replaced'
  SINGLE_USE = 'single_use'

  # Shipping statuses
  ORDERED = 'ordered'
  SHIPPED = 'shipped'
  DELIVERED = 'delivered'

  USER_EDITABLE_STATUS_CODES = [ACTIVE, SUSPENDED, TERMINATED]
  STATUS_CODES = [UNACTIVATED, ACTIVE, SUSPENDED, TERMINATED]
  DEACTIVATED_STATUS_CODES = [SUSPENDED, TERMINATED]
  TERMINATION_REASONS = [DAMAGED, LOST, STOLEN, OTHER, REPLACED, SINGLE_USE]
  DEFAULT_MODALITY = 'physical'

  enum template: { single_use: 'single_use', standard: 'standard' }

  belongs_to :account
  belongs_to :user
  belongs_to :companion, optional: true
  belongs_to :card_product, optional: true
  belongs_to :internal_counterparty, class_name: 'Counterparty', optional: true
  has_many :card_events
  has_many :traces, as: :source
  has_many :limit_restrictions, as: :limited_object
  has_many :trans
  has_many :digital_wallet_tokens
  has_many :rules, as: :source
  has_one :card_issue_record

  delegate :vault_client, to: :account
  delegate :primary_color,
           :secondary_color,
           :icon_top_color,
           :icon_bottom_color,
           to: :card_product
  delegate :fee_code,
           :fee_override_reason,
           :replaces_card_id,
           to: :card_issue_record,
           allow_nil: true

  after_create :generate_limit_restriction
  after_save :instrument_update, if: :should_instrument_update?
  after_save :sync_limit_restrictions, if: :saved_change_to_status?
  after_save :update_rules, if: :saved_change_to_status?

  STATUS_CODES.map { |code| scope code.to_sym, -> { where(status: code) } }

  scope :not_demo, -> { where(demo: false) }

  scope :fbo, -> { where(bank_client: Vault::Client::TP_FBO_KEY) }
  scope :miser, -> { where(bank_client: Vault::Client::TP_MISER_KEY) }
  scope :not_canceled, -> { where.not(status: TERMINATED) }
  scope :active, -> { where(status: ACTIVE) }
  scope :activated, -> { where.not(status: [TERMINATED, UNACTIVATED]) }

  scope :virtual, -> { where(modality: CardProduct::VIRTUAL_KEY) }
  scope :physical, -> { where(modality: CardProduct::PHYSICAL_KEY) }

  scope :issued_in_last_week, -> { where(created_at: 1.week.ago..Time.current) }

  scope :with_astra_counterparty,
        lambda {
          joins(:internal_counterparty).where(
            counterparties: {
              astra_status: Astra::Utils::ACTIVE_CARD_STATUS
            }
          )
        }

  after_commit :instrument_update
  after_create :activate, if: :virtual?
  after_save :update_name_on_rules, if: :saved_change_to_name?

  delegate :is_vip?, :bank, :risk_score, to: :account
  attr_accessor :skip_auto_activate

  def should_instrument_update?
    saved_change_to_status? || saved_change_to_name?
  end

  def instrument_update
    Sockets::Deliverer.new(
      obj: self,
      event: Sockets::Deliverer::EVENTS[:card_update]
    ).process
  end

  def activate
    return unless tp_id.present?
    return if skip_auto_activate

    Cards::Updater
      .new(card: self, user:)
      .update_status(new_status: 'active', skip_notification: true)
    reload
    instrument_update
  end

  def cardholder_name
    companion? ? companion.legal_name : user.legal_name
  end

  def editable_by_user?(u)
    user_id == u.id || (companion? && account.user_ids.include?(u.id))
  end

  def pan
    raw_card_data&.fetch(:pan, nil)
  end

  def cvv
    raw_card_data&.fetch(:cvv, nil)
  end

  def expiry_date
    Date.parse("#{expiration.slice(2..3)}-#{expiration.slice(0..1)}-01")
  end

  def tokenized_card_data
    @tokenized_card_data ||= PlasticClient.new.tokenize(id:)
  end

  def raw_card_data
    return @raw_card_data if @raw_card_data

    @raw_card_data =
      if demo || Rails.env.test?
        { pan: '4111111111111111', cvv: '123', expiration: '0529' }
      else
        Rails
          .cache
          .fetch("raw-card-data-#{id}", expires_in: 6.hours) do
            # fun way of saying "try once, if fails, try again"
            get_raw_card_data || get_raw_card_data
          end
      end
  end

  def get_raw_card_data
    r = vault_client.card_api.get(id: tp_id, include_card_data: true)
    return unless r.data.try(:id)

    { pan: r.data.pan, cvv: r.data.cvv, expiration: r.data.expiration }
  end

  def virtual?
    modality == CardProduct::VIRTUAL_KEY
  end

  def physical?
    modality == CardProduct::PHYSICAL_KEY
  end

  def companion?
    companion_id.present?
  end

  def active?
    status == ACTIVE
  end

  def activated?
    !terminated? && !unactivated?
  end

  def unactivated?
    status == UNACTIVATED
  end

  def terminated?
    status == TERMINATED
  end

  def deactivated?
    status.in?(DEACTIVATED_STATUS_CODES)
  end

  def suspended?
    status == SUSPENDED
  end

  def generate_limit_restriction
    return false unless bank_client == Vault::Client::TP_FBO_KEY

    Limits::Upserter.new(limited_object: self).process
  end

  def estimated_arrives_on
    shipped_on ? shipped_on + 7.days : created_at.to_date + 10.days
  end

  def shipping_status
    return DELIVERED if activated_at?
    return SHIPPED if estimated_shipped_range.include?(Date.current)
    return ORDERED if Date.current < estimated_arrival_range.first

    DELIVERED
  end

  def estimated_shipped_range
    (
      BankingDaysFrom.new(
        from: created_at.to_date,
        days_to_add: 2,
        historical: true
      ).calculate
    )..(
      BankingDaysFrom.new(
        from: created_at.to_date,
        days_to_add: 14,
        historical: true
      ).calculate
    )
  end

  def estimated_arrival_range
    (
      BankingDaysFrom.new(
        from: created_at.to_date,
        days_to_add: 7,
        historical: true
      ).calculate
    )..(
      BankingDaysFrom.new(
        from: created_at.to_date,
        days_to_add: 14,
        historical: true
      ).calculate
    )
  end

  def instrument_account_update
    account.instrument_update
  end

  def utilization
    @utilization ||= utilization_calc.result
  end

  def utilization_calc
    @utilization_calc ||= Cards::UtilizationQuery.new(card: self)
  end

  def max_limit_in_cents
    Limits::BankLimitFinder.amount_for(
      obj: self,
      limit_type:,
      period: LimitRestriction::PERIOD_DAY
    )
  end

  def limit_type
    if physical?
      LimitRestriction::PHYSICAL_CARD_KEY
    else
      LimitRestriction::VIRTUAL_CARD_KEY
    end
  end

  def sync_limit_restrictions
    limit_restrictions.map(&:enqueue_tp_sync)
  end

  def tp_data
    vault_client.card_api.get(id: tp_id)&.data
  end

  def tp_digital_wallet_token_data
    vault_client.digital_wallet_api.get_tokens(card_id: tp_id)&.data&.data
  end

  def update_risk_limits
    Limits::Upserter.new(
      limited_object: self,
      context: LimitRestriction::RISK_UPDATED_CONTEXT
    ).process
    return if updated_initial_limit_at

    update(updated_initial_limit_at: Time.current)
  end

  def update_name_on_rules
    rules.map do |r|
      r.update(
        name_criteria:
          Rules::CardCreator.new(card: self, user: nil, category: nil)
            .usable_name
      )
    end
  end

  def update_rules
    rules.map(&:archive) if status == TERMINATED
  end

  def registered_in_astra?
    internal_counterparty&.astra_status == Astra::Utils::ACTIVE_CARD_STATUS
  end
end
