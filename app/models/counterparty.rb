# == Schema Information
#
# Table name: counterparties
#
#  id                                   :bigint           not null, primary key
#  account_type                         :string           not null
#  astra_address_verified               :boolean          default(FALSE)
#  astra_interchange_category           :string
#  astra_pull_enabled                   :boolean          default(FALSE)
#  astra_push_enabled                   :boolean          default(FALSE)
#  astra_removed                        :boolean          default(FALSE)
#  astra_status                         :string
#  balances_supported                   :boolean
#  bank_city                            :string
#  bank_name                            :string
#  bank_postal_code                     :string
#  bank_state                           :string
#  bank_street_line_1                   :string
#  bank_street_line_2                   :string
#  blacklisted_at                       :datetime
#  cached_routing_number                :string
#  city                                 :string
#  context                              :string           default("transfer"), not null
#  deleted_at                           :datetime
#  email                                :string
#  encrypted_account_number             :string
#  expiration_date                      :date
#  identity_passed                      :boolean          default(FALSE), not null
#  internal_notes                       :string
#  last_available_balance               :integer          default(0), not null
#  last_balance_updates_at              :datetime
#  last_current_balance                 :integer          default(0), not null
#  linked                               :boolean          default(TRUE), not null
#  mask                                 :string
#  name                                 :string
#  name_on_account                      :string           not null
#  payment_method                       :string           default("ach")
#  plaid_access_token                   :string
#  plaid_client                         :string
#  plaid_data_first_load_at             :datetime
#  plaid_historical_update_completed_at :datetime
#  plaid_institution_name               :string
#  plaid_link_offline                   :boolean          default(FALSE), not null
#  plaid_provided_balance               :boolean          default(FALSE), not null
#  plaid_public_token                   :string
#  plaid_status                         :string
#  plaid_supported_products             :text             default([]), is an Array
#  plaid_verification_expired_at        :datetime
#  plaid_verification_status            :string
#  postal_code                          :string
#  risk_score                           :string
#  risk_updated_at                      :datetime
#  sardine_initially_synced_at          :datetime
#  sardine_status                       :string
#  sardine_synced_at                    :datetime
#  scope                                :string           default("personal")
#  state                                :string
#  street_line_1                        :string
#  street_line_2                        :string
#  tokenized_card_number                :string
#  tokenized_card_security_code         :string
#  zeta_identity_assessment             :string           default("unknown"), not null
#  created_at                           :datetime         not null
#  updated_at                           :datetime         not null
#  account_id                           :integer
#  archived_tp_id                       :string
#  astra_id                             :string
#  creator_id                           :integer          not null
#  deleted_by_id                        :integer
#  plaid_account_id                     :string
#  plaid_institution_id                 :string
#  plaid_webhook_id                     :string
#  risk_overrider_id                    :integer
#
# Indexes
#
#  cp_astra_unique                                        (astra_id,creator_id,deleted_at) UNIQUE
#  index_counterparties_on_account_id                     (account_id)
#  index_counterparties_on_account_id_and_context         (account_id,context) UNIQUE
#  index_counterparties_on_archived_tp_id                 (archived_tp_id)
#  index_counterparties_on_astra_id                       (astra_id)
#  index_counterparties_on_astra_status                   (astra_status)
#  index_counterparties_on_blacklisted_at                 (blacklisted_at)
#  index_counterparties_on_cached_routing_number          (cached_routing_number)
#  index_counterparties_on_context                        (context)
#  index_counterparties_on_creator_id                     (creator_id)
#  index_counterparties_on_deleted_at                     (deleted_at)
#  index_counterparties_on_encrypted_account_number       (encrypted_account_number)
#  index_counterparties_on_identity_passed                (identity_passed)
#  index_counterparties_on_last_balance_updates_at        (last_balance_updates_at)
#  index_counterparties_on_linked                         (linked)
#  index_counterparties_on_payment_method                 (payment_method)
#  index_counterparties_on_plaid_access_token             (plaid_access_token)
#  index_counterparties_on_plaid_account_id               (plaid_account_id)
#  index_counterparties_on_plaid_verification_expired_at  (plaid_verification_expired_at)
#  index_counterparties_on_risk_score                     (risk_score)
#  index_counterparties_on_sardine_synced_at              (sardine_synced_at)
#  index_counterparties_on_zeta_identity_assessment       (zeta_identity_assessment)
#

class Counterparty < ApplicationRecord
  include Automatable
  PAYMENT_METHODS = %w[ach wire check card]
  AUTO_VERIFICATION_KEY = 'pending_automatic_verification'
  MANUAL_VERIFICATION_KEY = 'pending_manual_verification'
  DEFAULT_PLAID_CLIENT = 'zeta'
  HIGH_RISK_SCORE = 'high'
  LOW_RISK_SCORE = 'low'
  DEFAULT_RISK_SCORE = HIGH_RISK_SCORE
  RISK_SCORES = [HIGH_RISK_SCORE, LOW_RISK_SCORE]

  belongs_to :creator, class_name: 'User'
  belongs_to :account, optional: true
  belongs_to :risk_overrider, class_name: 'Admin', optional: true
  has_many :accessible_counterparties
  has_many :users, through: :accessible_counterparties
  has_many :external_keys, as: :source
  has_many :external_transactions, as: :source
  has_many :plaid_identity_owners
  has_many :from_transfers, as: :from, class_name: 'Transfer'
  has_many :to_transfers, as: :to, class_name: 'Transfer'
  has_one :plaid_institution,
          primary_key: :plaid_institution_id,
          foreign_key: :external_id

  scope :active, -> { where(deleted_at: nil) }
  scope :visible, -> { where.not(context: :internal) }
  scope :astra_approved, -> { where(astra_status: 'approved') }
  scope :high_risk, -> { where(risk_score: HIGH_RISK_SCORE) }
  scope :eligible_for_ach_update,
        -> {
          where(linked: true, plaid_verification_expired_at: nil)
            .where.not(plaid_access_token: nil)
        }
  scope :eligible_for_risk_update,
        -> {
          joins(:from_transfers)
            .where(from_transfers: { status: Transfer::SENT_STATUS })
            .where(
              'transfers.transaction_appeared_at <= ?',
              BankingDaysFrom.new(
                from: Date.current,
                days_to_add: Counterparties::RiskUpdater::XFER_DAYS_AGO,
                historical: true
              ).calculate
            )
            .where(risk_score: HIGH_RISK_SCORE, context: 'transfer')
        }
  scope :plaid, -> { where.not(plaid_access_token: nil) }
  scope :astra, -> { where(context: 'astra') }

  after_create :update_funding_options
  after_save :update_funding_options, if: :should_notify_subscriptions?
  after_save :update_fraud_systems, if: :should_update_fraud?

  before_save :normalize_email

  alias_attribute :nickname, :name

  enum context: {
         paysomeone: 'paysomeone',
         transfer: 'transfer',
         internal: 'internal',
         astra: 'astra'
       }

  validates :payment_method, presence: true, inclusion: PAYMENT_METHODS
  validates :context,
            uniqueness: {
              scope: :account_id,
              message: '"internal" counterparty already exists for this account'
            },
            if: :is_internal_ach?

  def self.default_plaid_client
    PlaidApi::Base.new(keyset: DEFAULT_PLAID_CLIENT).client
  end

  def self.for_user(user)
    all.visible.where(creator_id: user.id)
  end

  PAYMENT_METHODS.map do |m|
    define_method "#{m}?" do
      payment_method == m
    end

    scope m.to_sym, -> { where(payment_method: m) }
  end

  def is_internal_ach?
    internal? && ach?
  end

  def tp_payment_data
    payment_info =
      case payment_method
      when 'wire'
        begin
          tp_data&.wire
        rescue StandardError
          {}
        end
      when 'ach'
        begin
          tp_data&.ach
        rescue StandardError
          {}
        end
      else
        nil
      end

    payment_info.blank? ? nil : payment_info
  end

  def account_number
    Caching::SimpleValue
      .new("counterparty-#{id}-AN", expire_in: 3.days)
      .fetch_no_nil { tp_payment_data&.dig('account_number') }
  end

  def routing_number
    Caching::SimpleValue
      .new("counterparty-#{id}-RN", expire_in: 3.days)
      .fetch_no_nil { tp_payment_data&.dig('routing_number') }
  end

  def high_risk?
    # TODO: we may want to handle high risk cards differently one
    #   day but for now, this is an ACH only metric
    return false if astra?

    risk_score == HIGH_RISK_SCORE
  end

  def astra?
    context == 'astra'
  end

  def tp_data
    return @tp_data if @tp_data
    key = external_keys.active.last
    return OpenStruct.new unless key&.token
    @tp_data =
      Vault::Client
        .new(context: key.client)
        .counterparty_api
        .get(id: key.token)
        .data
  end

  def bank_address
    Address::Domestic.new(
      city: bank_city,
      postal_code: bank_postal_code,
      state: bank_state,
      street_line_1: bank_street_line_1,
      street_line_2: bank_street_line_2
    )
  end

  def address
    Address::Domestic.new(
      city: city,
      postal_code: postal_code,
      state: state,
      street_line_1: street_line_1,
      street_line_2: street_line_2
    )
  end

  def external_key_for(client:, scope: ExternalKey::DEFAULT_SCOPE)
    external_keys.send(client).send(scope).first
  end

  def normalize_email
    self.email = email&.downcase
  end

  def balances
    Counterparties::BalancePresenter.new(counterparty: self).present
  end

  def update_balances(realtime_balances: false)
    Counterparties::Balance.new(
      counterparty: self,
      realtime_balances: realtime_balances
    ).fetch
  end

  def usable?
    check? ? address.usable? : external_keys.present?
  end

  def auth_passed?
    plaid_verification_status.in?(%w[automatically_verified manually_verified])
  end

  def plaid?
    plaid_client.present? && plaid_access_token.present?
  end

  def identity_passed?
    false
  end

  def active?
    deleted_at.nil?
  end

  def blacklisted?
    blacklisted_at?
  end

  def blacklist(account_num: account_number, routing_num: routing_number)
    return if blacklisted?
    update(
      blacklisted_at: Time.current,
      cached_routing_number: routing_num,
      encrypted_account_number:
        Fraud::DeterministicHash.new(value: account_num).hashed_value
    )
  end

  def remove_blacklist
    return unless blacklisted?
    update(
      blacklisted_at: nil,
      cached_routing_number: nil,
      encrypted_account_number: nil
    )
  end

  def logo_base64
    plaid_institution&.logo_base64
  end

  def brand_color
    plaid_institution&.primary_color
  end

  def all_transfers
    Transfer.where(from: self).or(Transfer.where(to: self))
  end

  def process_holds
    return false unless usable? && active?
    all_transfers.select { |t| !t.processed_at }.map(&:enqueue)
  end

  def flag_unlinked
    return unless linked?

    update(linked: false)
    ActivityEvent.create(
      event: Activity::Counterparties::Unlinked::EVENT,
      user: creator,
      meta: {
        id: id
      }
    )
  end

  def update_from_tp
    return true
  end # nothing to update

  def update_risk_score(
    new_score,
    risk_overrider: nil,
    bypass_override_lockout: false
  )
    return false if risk_overrider_id.present? unless bypass_override_lockout

    return if risk_score == new_score
    unless new_score.in?(RISK_SCORES)
      raise Exception.new("#{new_score} is not a valid risk score")
    end
    original_score = risk_score
    if update(
         risk_score: new_score,
         risk_overrider: risk_overrider,
         risk_updated_at: Time.current
       )
      SystemLog.create(
        source: self,
        context: 'info',
        event: 'counterparty_risk_score_updated',
        message:
          "Risk score changed from #{original_score || 'unknown'} to #{new_score}",
        creator: Admin.system_account
      )
    end
  end

  def should_notify_subscriptions?
    saved_change_to_created_at? || saved_change_to_last_available_balance? ||
      saved_change_to_last_current_balance? || saved_change_to_deleted_at? ||
      saved_change_to_name? || saved_change_to_plaid_institution_name? ||
      saved_change_to_risk_score? || saved_change_to_astra_status? ||
      saved_change_to_linked?
  end

  def update_funding_options
    Notifications::Event.instrument(
      Notifications::Event::FUNDING_OPTIONS_UPDATED,
      user_id: creator.id
    )
  end

  def should_update_fraud?
    saved_change_to_last_available_balance? ||
      saved_change_to_last_current_balance?
  end

  def update_fraud_systems
    Fraud::CounterpartySyncJob.perform_later(id: id)
  end

  def sync_plaid_recurring_data(async: true)
    if async
      Counterparties::RecurringTxSyncJob.perform_later(id: id)
    else
      Counterparties::RecurringTxSyncJob.new.perform(id: id)
    end
  end
end
