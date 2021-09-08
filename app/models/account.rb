# == Schema Information
#
# Table name: accounts
#
#  id                             :bigint           not null, primary key
#  bank_client                    :string           default("miser"), not null
#  bill_reserve_target_in_cents   :integer          default(0), not null
#  bill_reserve_window_days       :integer          default(14), not null
#  cards_issued_at                :datetime
#  category                       :string           default("checking"), not null
#  close_requested_at             :datetime
#  close_requester_type           :string
#  closed_at                      :datetime
#  closed_for_fraud               :boolean          default(FALSE), not null
#  closer_type                    :string
#  closure_reason                 :string
#  demo                           :boolean          default(FALSE), not null
#  environment_setup_at           :datetime
#  first_ach_deposit_available_at :datetime
#  first_ach_deposit_posted_at    :datetime
#  first_ach_deposit_processed_at :datetime
#  first_debited_at               :datetime
#  first_transaction_at           :datetime
#  initially_funded_at            :datetime
#  last_available_balance         :integer          default(0), not null
#  last_balance_updates_at        :datetime
#  last_current_balance           :integer          default(0), not null
#  last_transaction_posted_at     :datetime
#  last_updated_at                :datetime
#  mask                           :integer
#  name                           :string
#  nickname                       :string           default("Available to Spend"), not null
#  possible_close_date            :date
#  product_code                   :string           default("personal_checking"), not null
#  risk_score                     :string           default("standard"), not null
#  status                         :string           not null
#  tp_funded                      :boolean
#  tp_locked                      :boolean
#  tp_type                        :string
#  virtual_cards_issued_at        :datetime
#  created_at                     :datetime
#  updated_at                     :datetime
#  account_application_id         :integer          not null
#  bank_id                        :integer
#  close_requester_id             :integer
#  closer_id                      :integer
#  tp_id                          :string           not null
#
# Indexes
#
#  index_accounts_on_account_application_id  (account_application_id)
#  index_accounts_on_bank_id                 (bank_id)
#  index_accounts_on_cards_issued_at         (cards_issued_at)
#  index_accounts_on_close_requested_at      (close_requested_at)
#  index_accounts_on_closed_at               (closed_at)
#  index_accounts_on_closed_for_fraud        (closed_for_fraud)
#  index_accounts_on_demo                    (demo)
#  index_accounts_on_first_debited_at        (first_debited_at)
#  index_accounts_on_first_transaction_at    (first_transaction_at)
#  index_accounts_on_last_updated_at         (last_updated_at)
#  index_accounts_on_risk_score              (risk_score)
#  index_accounts_on_tp_id                   (tp_id) UNIQUE
#

class Account < ApplicationRecord
  MISER_ABILITIES = {
    physical_cards: true,
    virtual_cards: false,
    wire: false,
    mrdc: true
  }
  FBO_ABILITIES = {
    physical_cards: true,
    virtual_cards: true,
    wire: true,
    mrdc: false
  }

  include Migratable
  MICRODEPOSIT_THRESHOLD = 100

  belongs_to :account_application
  belongs_to :close_requester, polymorphic: true, optional: true
  belongs_to :closer, polymorphic: true, optional: true

  has_many :cards, dependent: :destroy
  has_many :bills
  has_many :bill_payments
  has_many :bill_counterparties
  has_many :balance_snapshots, dependent: :destroy, as: :obj
  has_many :check_deposits
  has_many :trans
  has_many :account_ownerships
  has_many :users, through: :account_ownerships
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
  has_many :limit_restrictions, as: :limited_object

  has_one :bill_info
  has_one :account_team
  has_one :team, through: :account_team
  has_one :internal_counterparty, -> { internal }, class_name: 'Counterparty'
  has_many :fbo_pending_migrations

  has_paper_trail ignore: %i[
                    updated_at
                    created_at
                    last_available_balance
                    last_current_balance
                    last_transaction_posted_at
                    last_updated_at
                  ]

  after_create :generate_bill_info_initial_state
  after_create :generate_limit_restrictions
  after_update :instrument_update
  after_update :notify_team, if: :should_notify_team?
  after_update :lock_or_unlock_account, if: :saved_change_to_tp_locked?

  scope :not_demo, -> { where(demo: false) }
  scope :pending_closure,
        -> { where.not(close_requested_at: nil).where(closed_at: nil) }
  scope :not_pending_closure,
        -> { where(close_requested_at: nil, closed_at: nil) }
  scope :closed, -> { where.not(closed_at: nil) }
  scope :not_closed, -> { where(closed_at: nil) }

  scope :fbo, -> { where(bank_client: Vault::Client::TP_FBO_KEY) }
  scope :miser, -> { where(bank_client: Vault::Client::TP_MISER_KEY) }

  alias_attribute :external_id, :tp_id

  def enable_for_migrating
    unless miser?
      raise FboMigration::Error.new("Account #{id} cannot be migrated")
    end
    team.update(feature_limited: true)
    users.map { |u| u.enable_feature(:fbo_migration) }
  end

  def has_ability?(ability)
    if bank_client == Vault::Client::TP_FBO_KEY
      FBO_ABILITIES[ability.to_sym] || false
    else
      MISER_ABILITIES[ability.to_sym] || false
    end
  end

  def abilities
    if bank_client == Vault::Client::TP_FBO_KEY
        FBO_ABILITIES
      else
        MISER_ABILITIES
      end.select { |a, v| v }
      .keys
      .map(&:to_s)
  end

  def bank_name
    fbo? ? 'Piermont Bank' : 'LendingClub Bank'
  end

  def bank_name_full
    fbo? ? 'Piermont Bank, Member FDIC' : 'LendingClub Bank, N.A., Member FDIC'
  end

  def bank_street_address
    fbo? ? '4 Bryant St. 3rd Fl' : '1 Harbor St. Ste 102'
  end

  def bank_city
    fbo? ? 'New York' : 'Boston'
  end

  def bank_state
    fbo? ? 'NY' : 'MA'
  end

  def bank_postal_code
    fbo? ? '10018' : '02210'
  end

  def account_type
    'checking'
  end

  def fbo?
    bank_client == Vault::Client::TP_FBO_KEY
  end

  def miser?
    bank_client == Vault::Client::TP_MISER_KEY
  end

  def create_internal_counterparty
    return internal_counterparty if internal_counterparty.present?
    creator =
      Counterparties::ManualCreator.new(
        params:
          OpenStruct.new(
            account_id: id,
            payment_method: 'ach',
            account_number: account_number,
            account_type: account_type,
            context: Counterparty.contexts[:internal],
            name: name || tp_data.name,
            routing_number: routing_number,
            bank_name: bank_name
          ),
        user: primary_user
      )
    creator.process
    reload.internal_counterparty
  end

  def primary_user
    @primary_user ||= users.find_by(user_type: 'primary')
  end

  def generate_bill_info_initial_state
    return true if bill_info.present?
    self.bill_info = BillInfo.create(account: self)
  end

  def vault_client
    @vault_client ||= Vault::Client.new(context: bank_client)
  end

  def should_notify_team?
    saved_change_to_status? || saved_change_to_tp_locked?
  end

  def beyond_account_open_notification_window?
    created_at < 5.minutes.ago
  end

  def lock_or_unlock_account
    if tp_locked
      Accounts::Locker.new(account: self).lock
    else
      if beyond_account_open_notification_window? && id != 149
        Accounts::Locker.new(account: self).unlock
      end
    end
  end

  def transfer_hold_days
    if over_age_threshold?
      Transfers::CompletionEstimator::NORMAL_HOLD_DAYS
    else
      Transfers::CompletionEstimator::NEW_HOLD_DAYS
    end
  end

  def over_age_threshold?
    created_at < Transfers::CompletionEstimator::AGE_THRESHOLD.days.ago
  end

  def instrument_update
    users.each do |user|
      Notifications::Event.instrument(
        Notifications::Event::ACCOUNT_UPDATED,
        id: id,
        user_id: user.id,
        balance_changed?:
          saved_change_to_last_available_balance? ||
            saved_change_to_last_current_balance? ||
            saved_change_to_bill_reserve_window_days?
      )
    end
  end

  def notify_team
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
    begin
      SlackNotifier.send(msg, eng: ENV['SERVER_ENV'] != 'production')
    rescue Exception
      # let this always fall through
    end
  end

  def user_ids
    users.map(&:id)
  end

  def pending_close?
    close_requested_at.present? && closed_at.nil?
  end

  def closed?
    closed_at.present?
  end

  def nickname
    'Available to Spend'
  end

  def routing_number
    Rails
      .cache
      .fetch("account-#{id}-RN", expires_in: 15.minutes) do
        tp_data.routing_number
      end
  end

  def account_number
    Rails
      .cache
      .fetch("account-#{id}-AN", expires_in: 15.minutes) do
        tp_data.account_number
      end
  end

  def funded?
    initially_funded_at.present?
  end

  def tp_data
    @tp_data ||= vault_client.account_api.get(id: tp_id)&.data
  end

  def balances
    Accounts::BalancePresenter.new(account: self).present
  end

  def raw_balance_data(force_refresh: false)
    @raw_balance_data ||=
      OpenStruct.new(
        Accounts::Balance.new(account: self).fetch(force_refresh: force_refresh)
      )
  end

  def update_from_tp
    if tp_data&.status && tp_data.account_number.present?
      self.mask = tp_data.account_number.last(4) if tp_data.account_number
      self.status = tp_data.status if tp_data.status
      self.tp_funded = tp_data.funded if tp_data.funded != nil
      self.tp_locked = tp_data.locked if tp_data.locked != nil
      self.save
    end
  end

  def available_balance(realtime: false)
    realtime ? raw_balance_data&.available_balance : last_available_balance
  end

  def current_balance(realtime: false)
    realtime ? raw_balance_data&.current_balance : last_available_balance
  end

  def mark_first_transaction(transaction:)
    update(first_transaction_at: transaction.display_date)
  end

  def can_transfer_to?(obj)
    if obj.is_a?(Subaccount)
      obj.account_id == id
    elsif obj.is_a?(Counterparty)
      obj.creator_id.in? user_ids
    else
      false
    end
  end

  def cards_issued?
    cards_issued_at.present?
  end

  def update_bill_reserve_window(days: 14)
    update(bill_reserve_window_days: days)
    bills.map(&:create_upcoming_payments)
  end

  def issue_cards(skip_notifications: false)
    return unless has_ability?(:physical_cards)
    return if cards_issued?
    Cards::IssuanceRecorderJob.perform_later(
      account_id: id,
      skip_notifications: skip_notifications
    )
  end

  def issue_virtual_cards
    return unless has_ability?(:virtual_cards)
    return if virtual_cards_issued_at.present?

    users.map do |user|
      Cards::InstantIssueVirtual.new(
        account: self,
        user: user,
        auto_activate: true
      ).process
    end

    update(virtual_cards_issued_at: Time.current)
  end

  def bill_reserve_window_end
    Date.current + bill_reserve_window_days.days
  end

  def eligible_for_user_refresh?
    return true if !last_balance_updates_at
    last_balance_updates_at < 5.minutes.ago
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
    if !last_active_balance_date
      last_active_balance_date =
        balance_snapshots
          .where(current_balance: 0)
          .order(:recorded_at)
          .first
          &.recorded_at
    end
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

  def rules
    @rules ||= Rule.for_account(self)
  end

  def generate_limit_restrictions
    account_limits = %w[ach_credit ach_debit mrdc]
    account_limits.map do |type|
      amount =
        if type == 'ach_credit'
          Accounts::TransferVelocityComparator::CREDIT_LIMIT_IN_CENTS
        elsif type == 'ach_debit'
          Accounts::TransferVelocityComparator::DEBIT_LIMIT_IN_CENTS
        else
          CheckDeposit::DEPOSIT_LIMIT_IN_CENTS
        end

      creator =
        Limits::Creator.new(
          creator: Admin.system_account,
          params: {
            creator_notes: "automated #{type} limit",
            limited_object_type: self.class.name,
            limited_object_id: id,
            limit_type: type,
            period: 'day',
            amount_in_cents: amount,
            activate_on: Time.current
          }
        )
      creator.create
    end
  end

  def mark_first_ach_deposit_processed
    return unless first_ach_deposit_processed_at.blank?
    update(first_ach_deposit_processed_at: Time.current)
    users.each do |u|
      Notifications::Event.instrument(
        Notifications::Event::FIRST_DEPOSIT_PROCESSED,
        user: u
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

  def has_card_transactions?
    trans.from_card.exists?
  end

  def has_direct_deposit?
    trans.direct_deposit.exists?
  end
end
