# == Schema Information
#
# Table name: accounts
#
#  id                                        :bigint           not null, primary key
#  account_number_archive                    :string
#  account_type                              :string           default("joint"), not null
#  account_type_updated_at                   :datetime
#  ach_trusted_at                            :datetime
#  bank_client                               :string           default("miser"), not null
#  bill_reserve_target_in_cents              :integer          default(0), not null
#  bill_reserve_window_days                  :integer          default(31), not null
#  cards_issued_at                           :datetime
#  category                                  :string           default("checking"), not null
#  close_requested_at                        :datetime
#  close_requester_type                      :string
#  closed_at                                 :datetime
#  closed_for_fraud                          :boolean          default(FALSE), not null
#  closer_type                               :string
#  closure_initiated_by                      :string
#  closure_reason                            :string
#  closure_workflow                          :string           default("standard")
#  consecutive_overdraft_days                :integer          default(0), not null
#  consecutive_zero_balance_days             :integer          default(0), not null
#  current_balance_in_cents_at_close         :integer
#  default_interest_rate                     :decimal(5, 5)    default(0.0), not null
#  demo                                      :boolean          default(FALSE), not null
#  deprecated_enabled_bank_features          :text             default([]), not null, is an Array
#  environment_setup_at                      :datetime
#  first_ach_deposit_available_at            :datetime
#  first_ach_deposit_posted_at               :datetime
#  first_ach_deposit_processed_at            :datetime
#  first_debited_at                          :datetime
#  first_direct_deposit_at                   :datetime
#  first_transaction_at                      :datetime
#  first_transfer_scheduled_at               :datetime
#  forex_exempt                              :boolean          default(FALSE), not null
#  funding_transfer_completed                :boolean          default(FALSE)
#  has_had_bill                              :boolean          default(FALSE)
#  has_had_goal                              :boolean          default(FALSE)
#  has_had_transfer                          :boolean          default(FALSE)
#  initially_funded_at                       :datetime
#  interest_disabled_at                      :datetime
#  interest_eligible                         :boolean          default(TRUE), not null
#  last_available_balance                    :integer          default(0), not null
#  last_balance_updates_at                   :datetime
#  last_current_balance                      :integer          default(0), not null
#  last_transaction_posted_at                :datetime
#  last_updated_at                           :datetime
#  lock_reason                               :text
#  lock_type                                 :string
#  mask                                      :integer
#  name                                      :string
#  nickname                                  :string           default("Available to Spend"), not null
#  notification_meta                         :jsonb            not null
#  original_account_type                     :string
#  pause_source_updates                      :boolean          default(FALSE)
#  possible_close_date                       :date
#  product_code                              :string           default("personal_checking"), not null
#  qualified_for_referral_full_conversion_at :datetime
#  risk_score                                :string           default("standard"), not null
#  risk_score_admin_override                 :boolean          default(FALSE), not null
#  rolling_avg_available_amount_in_cents     :integer
#  routing_number_archive                    :string
#  status                                    :string           not null
#  sunset_at                                 :datetime
#  sunset_method                             :string
#  tier                                      :string
#  tp_funded                                 :boolean
#  tp_locked                                 :boolean
#  tp_type                                   :string
#  virtual_cards_issued_at                   :datetime
#  zeta_locked_at                            :datetime
#  zeta_pay_eligible                         :boolean          default(FALSE), not null
#  created_at                                :datetime
#  updated_at                                :datetime
#  account_application_id                    :integer          not null
#  bank_id                                   :integer
#  close_requester_id                        :integer
#  closer_id                                 :integer
#  deprecated_household_id                   :integer
#  funding_transfer_id                       :integer
#  tp_id                                     :string           not null
#
# Indexes
#
#  index_accounts_on_account_application_id      (account_application_id)
#  index_accounts_on_bank_id                     (bank_id)
#  index_accounts_on_cards_issued_at             (cards_issued_at)
#  index_accounts_on_close_requested_at          (close_requested_at)
#  index_accounts_on_closed_at                   (closed_at)
#  index_accounts_on_closed_for_fraud            (closed_for_fraud)
#  index_accounts_on_consecutive_overdraft_days  (consecutive_overdraft_days)
#  index_accounts_on_demo                        (demo)
#  index_accounts_on_deprecated_household_id     (deprecated_household_id)
#  index_accounts_on_first_debited_at            (first_debited_at)
#  index_accounts_on_first_transaction_at        (first_transaction_at)
#  index_accounts_on_last_updated_at             (last_updated_at)
#  index_accounts_on_lock_type                   (lock_type)
#  index_accounts_on_risk_score                  (risk_score)
#  index_accounts_on_tier                        (tier)
#  index_accounts_on_tp_id                       (tp_id) UNIQUE
#  index_accounts_on_zeta_locked_at              (zeta_locked_at)
#

class Account < ApplicationRecord
  include ApplicationHelper
  include Migratable
  include FraudLimitable
  include ProductTestable
  include Automatable

  DEFAULT_INTEREST_RATE = 0.00 # 0%
  DD_TIER_INTEREST_RATE = 0.00 # 0%
  VIP_AVG_BALANCE_THRESHOLD = Tiers::Vip::AVG_BALANCE_MINIMUM_IN_CENTS

  JOINT_TYPE = 'joint'
  INDIVIDUAL_TYPE = 'individual'
  ACCOUNT_TYPES = [JOINT_TYPE, INDIVIDUAL_TYPE]
  MAX_PARTICIPANTS = 5
  LEADS_ID = 9867
  LEADS_MAX = 10

  BANK_LOCK_REASONS = %w[
    transactions_being_investigated_wire
    transactions_being_investigated_ACH
    transactions_being_investigated_card
    transactions_being_investigated_check_issued
    transactions_being_investigated_check_deposit
    identity_of_customer_being_investigated
  ]

  ######################
  #### ASSOCIATIONS ####
  ######################

  belongs_to :account_application
  belongs_to :close_requester, polymorphic: true, optional: true
  belongs_to :closer, polymorphic: true, optional: true
  belongs_to :bank, optional: true

  has_one :bill_info
  has_one :account_team, dependent: :destroy
  has_one :team, through: :account_team
  has_one :household, through: :team
  has_one :internal_counterparty, -> { internal }, class_name: 'Counterparty'
  belongs_to :funding_transfer, class_name: 'Transfer', optional: true

  has_many :bank_features
  has_many :bills
  has_many :bill_payments
  has_many :bill_counterparties
  has_many :balance_snapshots, dependent: :destroy, as: :obj
  has_one :latest_balance_snapshot,
          -> { order(recorded_at: :desc) },
          class_name: 'BalanceSnapshot',
          as: :obj
  has_many :cards, dependent: :destroy
  has_many :check_deposits
  has_many :trans
  has_many :account_ownerships
  has_many :users, through: :account_ownerships
  has_many :owners,
           -> { where(account_ownerships: { role: 'owner' }) },
           through: :account_ownerships,
           source: :user
  has_many :subaccounts
  has_many :goals
  has_many :recurring_transfers_from, class_name: 'RecurringTransfer', as: :from
  has_many :recurring_transfers_to, class_name: 'RecurringTransfer', as: :to
  has_many :transfers_from, class_name: 'Transfer', as: :from
  has_many :transfers_to, class_name: 'Transfer', as: :to
  has_many :statements
  has_many :card_issue_records
  has_many :possible_trans
  has_many :api_client_trackings, as: :source
  has_many :monthly_account_snapshots
  has_many :loss_records
  has_many :automations
  has_many :automation_rules, through: :automations
  has_many :recurring_item_streams, as: :source
  has_many :incoming_ach_data
  has_many :paycheck_streams
  has_many :companions
  has_many :invitations
  has_many :tax_documents

  has_one :referral_log,
          foreign_key: :referred_account_id,
          inverse_of: :referred_account

  ###################
  #### CALLBACKS ####
  ###################

  after_update :instrument_update, if: :should_instrument_update?
  after_update :notify_team, if: :should_notify_team?

  after_create :setup_environment, unless: :skip_environment_setup
  after_update :track_product_test_events

  after_save :trigger_initially_funded,
             if: :saved_change_to_initially_funded_at?

  after_save :notify_branch_of_dir_dep,
             if: :saved_change_to_first_direct_deposit_at?

  after_save :convert_referrals,
             if: :saved_change_to_qualified_for_referral_full_conversion_at?
  after_save :update_feature_adoption_level, if: :update_feature_adoption_level?
  after_commit :update_user_trackers
  after_save :trigger_card_sync, if: :locked_or_closed_status_changed?
  before_create :set_default_interest_rate
  before_save :zero_out_interest_rate, unless: :interest_eligible?

  ################
  #### SCOPES ####
  ################

  scope :not_demo, -> { where(demo: false) }
  scope :pending_closure,
        -> { where.not(close_requested_at: nil).where(closed_at: nil) }
  scope :not_pending_closure,
        -> { where(close_requested_at: nil, closed_at: nil) }
  scope :closed, -> { where.not(closed_at: nil) }
  scope :not_closed, -> { where(closed_at: nil) }
  scope :open, -> { where(status: 'open') }

  scope :fbo, -> { where(bank_client: Vault::Client::TP_FBO_KEY) }
  scope :miser, -> { where(bank_client: Vault::Client::TP_MISER_KEY) }

  scope :needs_funding,
        lambda {
          open.where(initially_funded_at: nil, first_transfer_scheduled_at: nil)
        }
  scope :interest_ineligible, -> { where(interest_eligible: false) }
  scope :interest_eligible, -> { where(interest_eligible: true) }
  scope :zeta_pay_eligible, -> { where(zeta_pay_eligible: true) }

  scope :joint, -> { where(account_type: JOINT_TYPE) }
  scope :individual, -> { where(account_type: INDIVIDUAL_TYPE) }

  scope :vip,
        lambda {
          open
            .joins(:monthly_account_snapshots)
            .where(
              monthly_account_snapshots: {
                is_vip: true,
                range_start: [
                  Date.current.beginning_of_month,
                  Date.current.beginning_of_month + 1.month
                ]
              }
            )
            .distinct
        }

  ###############
  #### SETUP ####
  ###############

  alias_attribute :external_id, :tp_id
  alias_attribute :available_balance, :last_available_balance
  alias_attribute :current_balance, :last_current_balance

  attr_accessor :skip_environment_setup

  def set_default_interest_rate
    self.default_interest_rate =
      interest_eligible == false ? 0 : DEFAULT_INTEREST_RATE
  end

  def zero_out_interest_rate
    self.default_interest_rate = 0
  end

  #############
  #### DSL ####
  #############

  def self.current_vip_apy
    format('%.2f',
           (Account.new.convert_apr_to_apy(DD_TIER_INTEREST_RATE) * 100))
  end

  def self.eligible_for_1099_this_year
    start_of_year = Date.parse("#{TaxFiling.current_filing_year}-01-01")

    Account.where(
      id:
        Tran
          .where(
            interest: true,
            occurred_at: start_of_year..start_of_year.end_of_year
          )
          .having('sum(amount_in_cents) >= 1000')
          .group(:account_id)
          .pluck(:account_id)
    )
  end

  ## Indirect Associations ##

  def primary_user
    # Personal accounts need to default to the first user on the account; user type may not be "primary"
    @primary_user ||= users.find_by(user_type: 'primary') || users.first
  end

  def rules
    @rules ||= Rule.for_account(self)
  end

  def user_ids
    users.map(&:id)
  end

  def pending_invitations
    invitations.not_deleted.not_expired.not_full_claimed
  end

  ## Risk ##

  RISK_SCORES = %w[standard low]

  RISK_SCORES.map do |r|
    define_method "#{r}_risk?" do
      risk_score == r
    end
  end

  ## Bank Related ##

  def open?
    status == 'open'
  end

  def vault_client
    @vault_client ||= Vault::Client.new(context: bank_client)
  end

  def fbo?
    bank_client == Vault::Client::TP_FBO_KEY
  end

  def miser?
    bank_client == Vault::Client::TP_MISER_KEY
  end

  def individual?
    account_type == INDIVIDUAL_TYPE
  end

  def joint?
    account_type == JOINT_TYPE
  end

  def owner_first_names
    @owner_first_names ||=
      users
      .map(&:first_name)
      &.to_sentence(two_words_connector: ' & ', last_word_connector: ' & ')
  end

  def tp_data(force_refresh: false)
    if force_refresh
      @tp_data = vault_client.account_api.get(account: self)&.data
    else
      @tp_data ||= vault_client.account_api.get(account: self)&.data
    end
  end

  def locked?
    tp_locked || zeta_locked_at.present?
  end

  def balances
    @balances ||= Accounts::BalancePresenter.new(account: self).present
  end

  def updated_balance_data
    @updated_balance_data ||= Accounts::BalanceUpdater.new(account: self).fetch
  end

  def fees
    @fees ||= Accounts::FeePresenter.new(account: self).present
  end

  def routing_cache_key
    "account-#{id}-RN"
  end

  def account_number_cache_key
    "account-#{id}-AN"
  end

  def set_routing_number(n)
    return unless n && n.present?

    Rails.cache.write(routing_cache_key, n, expires_in: 2.hours)
  end

  def set_account_number(n)
    return unless n && n.present?

    Rails.cache.write(account_number_cache_key, n, expires_in: 2.hours)
  end

  def routing_number
    if demo
      '111111111111'
    else
      Caching::SimpleValue
        .new(routing_cache_key, expire_in: 3.months)
        .fetch_no_nil do
          tp_data&.routing_number
      rescue StandardError
        nil
        end
    end
  end

  def account_number
    if demo
      '00000000000'
    else
      Caching::SimpleValue
        .new(account_number_cache_key, expire_in: 8.hours)
        .fetch_no_nil do
          tp_data&.account_number
      rescue StandardError
        nil
        end
    end
  end

  def current_month_snapshot
    monthly_account_snapshots.find_by(
      month: Date.today.month,
      year: Date.today.year
    )
  end

  def next_month_snapshot
    monthly_account_snapshots.find_by(
      month: 1.month.from_now.month,
      year: 1.month.from_now.year
    )
  end

  def last_month_snapshot
    monthly_account_snapshots.find_by(
      month: 1.month.ago.month,
      year: 1.month.ago.year
    )
  end

  def current_interest_rate
    convert_apr_to_apy(
      current_month_snapshot&.interest_rate || default_interest_rate
    )
  end

  def next_month_interest_rate
    convert_apr_to_apy(
      next_month_snapshot&.interest_rate || default_interest_rate
    )
  end

  def last_month_interest_rate
    convert_apr_to_apy(
      last_month_snapshot&.interest_rate || default_interest_rate
    )
  end

  # interest rate as a percentage, should still be a float/decimal
  def apy
    current_interest_rate * 100
  end

  def next_month_apy
    next_month_interest_rate * 100
  end

  def last_month_apy
    last_month_interest_rate * 100
  end

  def apy_string
    '%.2f' % apy
  end

  def next_month_apy_string
    '%.2f' % next_month_apy
  end

  def last_month_apy_string
    '%.2f' % last_month_apy
  end

  def max_earnable_apy
    return 0 unless interest_eligible

    convert_apr_to_apy(DD_TIER_INTEREST_RATE) * 100
  end

  def is_vip?
    (current_month_snapshot&.is_vip? || false) ||
      (next_month_snapshot&.is_vip? || false)
  end

  def zeta_plus_subscribed?
    household&.zeta_plus_subscribed?
  end

  def max_earnable_apy_string
    '%.2f' % max_earnable_apy
  end

  ## Status ##

  def attempted_funding?
    initially_funded_at.present? || first_transfer_scheduled_at.present? ||
      Transfer
        .where(from_type: 'Counterparty', account: self)
        .not_canceled
        .exists?
  end

  def pending_close?
    close_requested_at.present? && closed_at.nil?
  end

  def submitted_for_closure?
    status == 'close_pending'
  end

  def dormant?
    last_current_balance == 0
  end

  def closed?
    closed_at.present?
  end

  def funded?
    initially_funded_at.present?
  end

  def funding_initiated?
    funded? || first_transfer_scheduled_at.present?
  end

  def beyond_account_open_notification_window?
    created_at < 5.minutes.ago
  end

  def has_card_transactions?
    trans.from_card.exists?
  end

  def has_direct_deposit?
    trans.direct_deposit.exists?
  end

  # Regardless of subscription status, are there any
  # existing or potential automations?
  def recurring_deposit_suggestions_exist?
    RecurringDeposits::Suggestions.new(
      account: self,
      include_paycheck_streams: true
    ).list.any?
  end

  def active_automation_exists?
    automations.active.not_deleted.exists?
  end

  def cards_issued?
    cards_issued_at.present?
  end

  def should_notify_team?
    saved_change_to_status? || saved_change_to_tp_locked?
  end

  def locked_or_closed_status_changed?
    saved_change_to_closed_at? || saved_change_to_status? ||
      saved_change_to_tp_locked?
  end

  def enabled_bank_features
    bank_features.active.pluck(:name)
  end

  def enabled_feature?(feature)
    bank_features.active.exists?(name: feature.to_s)
  end

  def transfer_hold_days
    Transfers::CompletionEstimator::PROCESSING_DAYS
  end

  def over_age_threshold?
    created_at < 30.days.ago
  end

  def had_a_direct_deposit?
    first_direct_deposit_at.present?
  end

  def can_zeta_book_transfer_to?(obj)
    # external_id is delegated to account by the subaccount, so this returns true
    # for both the parent Account and its child Subaccounts
    obj.external_id == external_id
  end

  def bill_reserve_window
    30.days.ago..bill_reserve_window_end
  end

  def bill_reserve_window_end(timezone: nil)
    # Bill reserve window needs to be time-zone aware and take today into account.
    Time.current.in_time_zone(timezone || User::DEFAULT_TIMEZONE).to_date +
      (bill_reserve_window_days.days - 1)
  end

  def eligible_for_user_refresh?
    return true unless last_balance_updates_at

    last_balance_updates_at < 2.minutes.ago
  end

  def eligible_for_1099_in?(year)
    start_of_year = Date.parse("#{year}-01-01")

    Tran.where(
      interest: true,
      occurred_at: start_of_year..start_of_year.end_of_year
    ).sum(:amount_in_cents) >= 1000
  end

  def initial_funding_transaction
    trans.not_hold.credit.order(:occurred_at).first
  end

  def inactive_close_date
    last_active_balance_date =
      balance_snapshots
      .where.not(current_balance: 0)
      .order(:recorded_at)
      .last
      &.recorded_at
    last_active_balance_date ||= balance_snapshots
                                 .where(current_balance: 0)
                                 .order(:recorded_at)
                                 .first
                                 &.recorded_at
    return nil unless last_active_balance_date

    snaps =
      balance_snapshots.where(
        'recorded_at >= ?',
        last_active_balance_date + 1.day
      )
    if snaps.where('current_balance > 0').exists? || snaps.length < 70
      return nil
    end

    last_active_balance_date + 90.days
  end

  #################
  #### ACTIONS ####
  #################

  def setup_environment
    Accounts::EnvironmentSetup.new(account: self).process
  end

  def update_from_tp(async: false)
    if async
      Accounts::UpdaterJob.perform_later(account_id: id)
    else
      Accounts::Updater.new(account: self, force_refresh: true).process
    end
  end

  def mark_first_transaction(transaction:)
    update(first_transaction_at: transaction.display_date)

    Analytics::Tracker.track_first_credit_transaction(
      user: users.order(:created_at).first,
      account: self
    )
  end

  def update_bill_reserve_window(days: 14)
    update(bill_reserve_window_days: days)
    bills.map(&:create_upcoming_payments)
  end

  def handle_after_funding
    return if cards_issued?

    initial_user = users.order(:created_at).first
    Analytics::Tracker.track_funding_initiated(
      user: initial_user,
      account: self
    )
  end

  def issue_physical_cards
    Accounts::IssueCards.new(account: self, modality: CardProduct::PHYSICAL_KEY)
                        .process
  end

  def mark_first_ach_deposit_processed(transfer:)
    return unless first_ach_deposit_processed_at.blank?

    update(first_ach_deposit_processed_at: Time.current)
    users.each do |u|
      next if ActivityEvent.exists?(
        user: u,
        event: Activity::Transfers::FirstDepositProcessed::EVENT
      )

      ActivityEvent.create(
        event: Activity::Transfers::FirstDepositProcessed::EVENT,
        user: u,
        meta: {
          id:,
          transfer_id: transfer.id
        }
      )
    end
  end

  def mark_first_ach_deposit_posted
    return unless first_ach_deposit_posted_at.blank?

    update(first_ach_deposit_posted_at: Time.current)
  end

  def mark_first_ach_deposit_funds_available
    return unless first_ach_deposit_available_at.blank?

    update(first_ach_deposit_available_at: Time.current)
  end

  def should_instrument_update?
    saved_change_to_last_available_balance? ||
      saved_change_to_last_current_balance? || saved_change_to_closed_at ||
      saved_change_to_created_at || saved_change_to_bill_reserve_window_days ||
      saved_change_to_zeta_pay_eligible || saved_change_to_has_had_bill? || saved_change_to_has_had_goal?
  end

  def instrument_update
    Sockets::Deliverer.new(
      obj: self,
      event: Sockets::Deliverer::EVENTS[:account_update]
    ).process
  end

  def notify_team
    return unless users.present?

    msg =
      if saved_change_to_status? && beyond_account_open_notification_window?
        "Account ##{id} changed status to #{
          status
        }. https://jarvis.askzeta.com/users/show?id=#{users.first.id}"
      elsif saved_change_to_tp_locked?
        "Account ##{id} is now #{
          tp_locked ? 'LOCKED' : 'UNLOCKED'
        }. https://jarvis.askzeta.com/users/show?id=#{users.first.id}"
      end

    return unless msg.present?

    Canary::Escalations::Slack.notify(msg, channel: :cx)
  end

  def update_feature_adoption_level
    Teams::FeatureAdoptionLevel.update(team:) if team
  end

  def update_feature_adoption_level?
    saved_change_to_initially_funded_at? ||
      saved_change_to_first_transfer_scheduled_at?
  end

  def convert_referrals
    # TODO: Once we support multiple conversion/full conversion triggers, scope to
    # only ReferralLogs w/"first_direct_deposit" as payout or conversion trigger, and
    # use correct method (convert vs convert_full)
    Referrals::Conversion.new(user: primary_user).convert_full
  end

  def trigger_card_sync
    card_ids.each { |c_id| Cards::UpdateJob.perform_later(id: c_id) }
  end

  def trigger_initially_funded
    initial_user = users.order(:created_at).first
    return unless initial_user

    Analytics::Tracker.track_first_time_funded(
      user: initial_user,
      account: self
    )
  end

  def eligible_for_adjustment?
    !miser? && !closed? && !pending_close?
  end

  def update_consecutive_overdraft_days
    return update(consecutive_overdraft_days: 0) if last_current_balance >= 0

    i = 0
    snapshots = balance_snapshots.order(recorded_at: :desc)
    bs = snapshots[i]
    while bs && bs.current_balance < 0
      i += 1
      bs = snapshots[i]
    end

    update(consecutive_overdraft_days: i)
  end

  def update_consecutive_zero_balance_days
    return update(consecutive_zero_balance_days: 0) if last_current_balance > 0

    i = 0
    snapshots = balance_snapshots.order(recorded_at: :desc)
    bs = snapshots[i]
    while bs && bs.current_balance == 0
      i += 1
      bs = snapshots[i]
    end

    update(consecutive_zero_balance_days: i)
  end

  def track_product_test_events
    if saved_change_to_first_transfer_scheduled_at?
      ProductTests::EventTracker.new(
        event: 'scheduled-transfer',
        user: primary_user
      ).process
    elsif saved_change_to_initially_funded_at?
      ProductTests::EventTracker.new(
        event: 'account-funded',
        user: primary_user
      ).process
    end
  end

  def update_user_trackers
    segments = []
    if saved_change_to_created_at? ||
       saved_change_to_funding_transfer_completed?
      segments << 'application'
    end
    segments << 'balance' if saved_change_to_last_current_balance?
    if saved_change_to_initially_funded_at? ||
       saved_change_to_first_transfer_scheduled_at? ||
       saved_change_to_funding_transfer_completed?
      segments << 'funding'
    end
    segments << 'all' if saved_change_to_closed_at?

    return unless segments.present?

    users.map do |u|
      Users::HiveSubscribeJob
        .set(wait_until: 1.minute.from_now)
        .perform_later(id: u.id, segments:)
    end
  end

  def notify_branch_of_dir_dep
    return unless primary_user&.global_id

    Analytics::Tracker.track_direct_deposit(user: primary_user, account: self)
  end

  def update_trust_level
    Accounts::TrustChecker.new(account: self).process
  end

  def first_credit_tran
    @first_credit_tran ||=
      trans.real.credit.not_microdeposit.order(:bank_timestamp).first
  end

  def default_virtual_card_product(user: nil)
    rotation_enabled =
      ENV.fetch('ENABLE_VIRTUAL_CARD_PRODUCT_ROTATION', 'false') == 'true'

    rotate_card_product =
      rotation_enabled && team&.subscriptions&.active&.exists?

    if rotate_card_product
      CardProduct.default_rotating_virtual_for_account(
        account: self,
        user: user || primary_user
      )
    else
      CardProduct.default_virtual(
        bank_client:,
        account_type:
      )
    end
  end

  def default_physical_card_product
    CardProduct.default_physical(
      bank_client:,
      account_type:
    )
  end

  def update_virtual_card_initial_limits
    eligible_cards =
      cards.virtual.where(
        update_initial_limit_at: nil,
        updated_initial_limit_at: nil
      )
    return unless eligible_cards.present?

    return unless first_credit_tran

    # keep this timing in sync with Limits::Overrides::VirtualCard#applicable?
    eligible_cards.map do |card|
      if first_credit_tran.transfer&.odfi?
        card.update(
          update_initial_limit_at:
            (first_credit_tran.bank_timestamp || Time.current) + 12.hours
        )
      else
        card.update(update_initial_limit_at: Time.current)
        card.update_risk_limits
      end
    end
  end

  def update_card_limits
    cards.not_canceled.map(&:update_risk_limits)
  end

  def sync_recurring_item_streams
    Accounts::RecurringIdentifier.new(account: self).process
  end

  def reopen!
    update(
      status: 'open',
      closed_at: nil,
      closer: nil,
      closure_reason: nil,
      close_requested_at: nil,
      closure_initiated_by: nil
    )
    team.update(archived_at: nil, archiver: nil)
    update_from_tp
  end

  def involved_in_fraud?
    closed_for_fraud ||
      ['fraud', 'charge off', 'chargeoff'].any? do |item|
        closure_initiated_by.to_s&.downcase&.include?(item)
      end
  end

  # this uses the same logic as remaining owners but doesnt have
  # an exclusion rule for individual accounts
  def remaining_companion_slots
    remaining_owner_slots(allow_individual_accounts: true)
  end

  def remaining_owner_slots(allow_individual_accounts: false)
    return 0 if individual? && !allow_individual_accounts

    ct =
      max_participants - account_ownerships.count - companions.active.count -
      household.pending_invitations.where(account: self).count
    ct.negative? ? 0 : ct
  end

  def max_participants
    return LEADS_MAX if id == LEADS_ID

    MAX_PARTICIPANTS
  end

  def astra_id_for(user:)
    account_ownerships.find_by(user_id: user.id).astra_id
  end

  def astra_debit_card_id_for(user:)
    astra_debit_card_for(user:)&.internal_counterparty&.astra_id
  end

  def astra_debit_card_for(user:)
    eligible_cards =
      user.cards.where(account: self).active.virtual.order(:created_at)

    # TODO: ENG-6898 (internal card-linked astra counterparty)
    eligible_cards.with_astra_counterparty.first || eligible_cards.first
  end

  def get_best_counterparty_for_sunset_closure
    # get counterparties added by account owners via Plaid that have been registered in TP
    counterparties_for_owners = Counterparty.where(creator_id: user_ids,
                                                   payment_method: 'ach',
                                                   context: 'transfer').select do |c|
      c.external_keys.present?
    end

    # if there are no counterparties, we can't do anything.
    return nil if counterparties_for_owners.empty?

    # of the counterparties, find those that have a low risk score
    high_trust_counterparties = counterparties_for_owners.select do |counterparty|
      counterparty.risk_score == 'low'
    end

    if high_trust_counterparties.present?

      last_ach_from_trusted = Transfer.where(from: high_trust_counterparties).or(Transfer.where(to: high_trust_counterparties)).where(status: 'sent').order(:processed_at).last

      # if an ACH happened for the high trust counterparties, get the last used from, thats the one we're gonna send funds back to.
      if last_ach_from_trusted.present?
        return last_ach_from_trusted.from.is_a?(Counterparty) ? last_ach_from_trusted.from : last_ach_from_trusted.to
      end

      # there have been no ACHs from high trust counterparties. Lets just take the most recently added.
      return high_trust_counterparties.sort_by(&:created_at).last
    end

    # if you get this far there are no high trust counterparties.
    # Lets test the low trust ones to see if one had good ACHs.
    #
    low_trust_counterparties = counterparties_for_owners.select do |counterparty|
      counterparty.risk_score == 'high'
    end

    return unless low_trust_counterparties.present?

    last_ach = Transfer.where(from: low_trust_counterparties).or(Transfer.where(to: low_trust_counterparties)).where(status: 'sent').order(:processed_at).last

    # if an ACH happened for the low trust counterparties, get the last used from, thats the one we're gonna send funds back to.
    if last_ach.present?
      return last_ach.from.is_a?(Counterparty) ? last_ach.from : last_ach.to
    end

    # there have been no ACHs from low trust counterparties. Dont trust any.
    nil
  end
end
