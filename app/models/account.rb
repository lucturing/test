# == Schema Information
#
# Table name: accounts
#
#  id                                 :bigint           not null, primary key
#  access_token                       :string
#  access_token_at_close              :string
#  account_limit                      :bigint
#  available_balance                  :bigint
#  balance_updated_at                 :datetime
#  category                           :string           default("processing")
#  closed_at                          :datetime
#  credit_api_enabled                 :boolean          default(FALSE)
#  current_balance                    :bigint
#  do_not_sync                        :boolean          default(FALSE)
#  first_processing_completed_at      :datetime
#  historical_processing_completed_at :datetime
#  linked                             :boolean          default(FALSE), not null
#  mask                               :string
#  nickname                           :string
#  no_transactions_before             :datetime
#  offline                            :boolean          default(FALSE)
#  offlined_at                        :datetime
#  ownership                          :string           default("personal")
#  partner_balance_viewable           :boolean          default(FALSE), not null
#  partner_transaction_viewable       :boolean          default(FALSE), not null
#  plaid_available_products           :text             default([]), is an Array
#  plaid_name                         :string
#  plaid_official_name                :string
#  plaid_primary_type                 :string
#  plaid_sub_type                     :string
#  public_token                       :string
#  shadow                             :boolean          default(FALSE)
#  system                             :boolean          default(FALSE), not null
#  transactions_updated_at            :datetime
#  unlinked_at                        :datetime
#  visibility                         :string           default("private")
#  created_at                         :datetime         not null
#  updated_at                         :datetime         not null
#  institution_id                     :integer
#  plaid_webhook_id                   :string
#  promoted_to_account_id             :integer
#  user_id                            :integer          not null
#
# Indexes
#
#  index_accounts_on_access_token_at_close               (access_token_at_close)
#  index_accounts_on_category                            (category)
#  index_accounts_on_closed_at                           (closed_at)
#  index_accounts_on_credit_api_enabled                  (credit_api_enabled)
#  index_accounts_on_do_not_sync                         (do_not_sync)
#  index_accounts_on_first_processing_completed_at       (first_processing_completed_at)
#  index_accounts_on_historical_processing_completed_at  (historical_processing_completed_at)
#  index_accounts_on_institution_id                      (institution_id)
#  index_accounts_on_nickname                            (nickname)
#  index_accounts_on_offline                             (offline)
#  index_accounts_on_offlined_at                         (offlined_at)
#  index_accounts_on_ownership                           (ownership)
#  index_accounts_on_plaid_available_products            (plaid_available_products)
#  index_accounts_on_plaid_name                          (plaid_name)
#  index_accounts_on_plaid_webhook_id                    (plaid_webhook_id)
#  index_accounts_on_shadow                              (shadow)
#  index_accounts_on_system                              (system)
#  index_accounts_on_unlinked_at                         (unlinked_at)
#  index_accounts_on_user_id                             (user_id)
#  index_accounts_on_visibility                          (visibility)
#

class Account < ApplicationRecord
  belongs_to :account_application

  has_many :cards, dependent: :destroy
  has_many :balance_snapshots, dependent: :destroy
  has_many :trans
  has_many :account_ownerships
  has_many :users, through: :account_ownerships
  has_many :recurring_transfers_from, class_name: 'RecurringTransfer', as: :from
  has_many :recurring_transfers_to, class_name: 'RecurringTransfer', as: :to
  has_many :transfers_from, class_name: 'Transfer', as: :from
  has_many :transfers_to, class_name: 'Transfer', as: :to
  has_many :statements

  scope :not_demo, -> { where(demo: false) }

  def user_ids
    users.map(&:id)
  end

  def routing_number
    tp_data.routing_number
  end

  def account_number
    tp_data.account_number
  end

  def funded?
    initially_funded_at.present?
  end

  def tp_data
    @tp_data ||= Treasury::Account.new(account: self).retrieve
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
    self.mask = tp_data.account_number.last(4) if tp_data.account_number
    self.status = tp_data.status if tp_data.status
    self.tp_funded = tp_data.funded if tp_data.funded != nil
    self.tp_locked = tp_data.locked if tp_data.locked != nil
    self.save
  end

  def available_balance(realtime: false)
    realtime ? raw_balance_data&.available_balance : last_available_balance
  end

  def current_balance(realtime: false)
    realtime ? raw_balance_data&.current_balance : last_available_balance
  end

  def mark_first_transaction(transaction:)
    update(first_transaction_at: transaction.display_date)
    users.map do |user|
      ActivityEvent.create(
        event: 'first_account_transaction',
        user: user,
        meta: { id: id, transaction_id: transaction.id }
      )
    end
  end

  def can_transfer_to?(obj)
    if obj.is_a?(Goal)
      ids_freq = Hash.new(0)
      user_ids.map(&:to_s).map { |v| ids_freq[v] += 1 }
      obj_ids_freq = Hash.new(0)
      obj.user_ids.map(&:to_s).map { |v| obj_ids_freq[v] += 1 }
      ids_freq == obj_ids_freq
    elsif obj.is_a?(Counterparty)
      obj.creator_id.in? user_ids
    else
      false
    end
  end

  def cards_issued?
    cards_issued_at.present?
  end

  def issue_cards
    users.map do |user|
      if user.cards.where(account: self).exists?
        Raven.capture_message(
          "User #{user.id} already has a card for Account #{id}"
        )
        next
      end
      if user.tp_person_id.nil?
        Treasury::Person.new.update_local_person_ids_from_account(account: self)
      end
      ::Cards::IssueCardJob.perform_later(user_id: user.id, account_id: id)
    end
    update(cards_issued_at: Time.now.utc)
  end
end
