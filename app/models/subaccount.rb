# == Schema Information
#
# Table name: subaccounts
#
#  id                           :bigint           not null, primary key
#  archived_at                  :datetime
#  autosave_after_completed     :boolean          default(FALSE)
#  balance_in_cents             :integer          default(0)
#  balance_in_cents_at_close    :integer
#  completed_at                 :datetime
#  emoji                        :string
#  funded_full_at               :datetime
#  funded_half_at               :datetime
#  funded_quarter_at            :datetime
#  funded_three_quarters_at     :datetime
#  nickname                     :string           not null
#  purpose                      :string           not null
#  skip_milestone_notifications :boolean          default(FALSE)
#  soft_archived_at             :datetime
#  target_amount_in_cents       :integer
#  target_date                  :date
#  type                         :string
#  created_at                   :datetime         not null
#  updated_at                   :datetime         not null
#  account_id                   :integer          not null
#  archiver_id                  :integer
#  bill_id                      :bigint
#  creator_id                   :integer          not null
#
# Indexes
#
#  index_subaccounts_on_account_id        (account_id)
#  index_subaccounts_on_archived_at       (archived_at)
#  index_subaccounts_on_bill_id           (bill_id)
#  index_subaccounts_on_completed_at      (completed_at)
#  index_subaccounts_on_soft_archived_at  (soft_archived_at)
#  index_subaccounts_on_target_date       (target_date)
#

class Subaccount < ApplicationRecord
  include Migratable
  include Automatable
  belongs_to :creator, class_name: 'User'
  belongs_to :archiver, class_name: 'User', optional: true
  belongs_to :account
  has_one :team, through: :account
  has_one :conversation, as: :source
  has_many :users, through: :account
  belongs_to :auto_source, class_name: 'Account', optional: true
  has_many :ledger_items
  has_many :incoming_onetime_transfers,
           lambda {
             not_completed.not_canceled.not_errored.where(
               recurring_transfer_id: nil,
               source_type: nil,
               process_now: false
             )
           },
           class_name: 'Transfer',
           as: :to
  has_many :incoming_recurring_transfers,
           -> { not_deleted },
           class_name: 'RecurringTransfer',
           as: :to
  has_many :incoming_automation_rule_disbursements,
           -> { where(source_type: 'AutomationRule') },
           class_name: 'AutomationDisbursement',
           as: :target
  has_many :incoming_automation_rules,
           class_name: 'AutomationRule',
           through: :incoming_automation_rule_disbursements,
           source: :source
  has_many :incoming_automations,
           -> { active.not_deleted.distinct },
           class_name: 'Automation',
           through: :incoming_automation_rules,
           source: :automation
  has_many :subaccount_user_preferences

  validates_presence_of :purpose, :nickname, :creator_id

  scope :goal, -> { where(type: 'Goal') }
  scope :bill_reserve, -> { where(type: 'BillReserve') }
  scope :active, -> { where(archived_at: nil, soft_archived_at: nil) }
  scope :archived, -> { where.not(archived_at: nil) }
  scope :soft_archived,
        -> { where(archived_at: nil).where.not(soft_archived_at: nil) }

  after_save :instrument_update, if: :should_instrument_update?
  after_save :touch_account, if: :should_touch_account?
  after_create :generate_onboarding_conversation,
               if: :should_generate_onboarding_conversation?
  after_create :create_user_preferences

  delegate :bank_client, :external_id, to: :account

  def create_user_preferences
    users.each do |user|
      SubaccountUserPreference
        .find_or_initialize_by(user_id: user.id, subaccount_id: id)
        .update(position: -1) # -1 forces to top of list
    end
  end

  def primary_account
    creator.accounts.last
  end

  def name
    nickname
  end

  def active?
    archived_at.nil? && soft_archived_at.nil?
  end

  def archived?
    !archived_at.nil?
  end

  def soft_archived?
    !soft_archived_at.nil?
  end

  def can_zeta_book_transfer_to?(obj)
    # external_id is delegated to account, so this returns true for both the
    # parent Account and its child Subaccounts
    obj.external_id == external_id
  end

  def automated?
    incoming_automations&.exists?
  end

  def should_instrument_update?
    saved_change_to_archived_at? || saved_change_to_balance_in_cents? ||
      saved_change_to_nickname? || saved_change_to_soft_archived_at? ||
      saved_change_to_target_amount_in_cents? || saved_change_to_target_date? ||
      saved_change_to_type? || saved_change_to_completed_at? ||
      saved_change_to_emoji? || saved_change_to_nickname?
  end

  def instrument_update
    if is_a?(Goal)
      Sockets::Deliverer.new(
        obj: self,
        event: Sockets::Deliverer::EVENTS[:goal_update]
      ).process
    elsif is_a?(BillReserve)
      Sockets::Deliverer.new(
        obj: Bill.find(bill_id),
        event: Sockets::Deliverer::EVENTS[:bill_update]
      ).process
    end
  end

  def update_balance
    RedisMutex.with_lock("Subaccount.update_balance.#{id}") do
      update(balance_in_cents: last_ledger_item_balance)
    end
  rescue RedisMutex::LockError
    # try again if need be. Timeout is a second
    update_balance if balance_in_cents != last_ledger_item_balance
  end

  def last_ledger_item_balance
    LedgerItem
      .where(subaccount: self)
      .order(created_at: :desc)
      .first
      &.ending_balance_in_cents || 0
  end

  def incoming_contributions
    (incoming_onetime_transfers + incoming_recurring_transfers + incoming_automations).map do |transfer|
      ::Subaccounts::ContributionPresenter.new(transfer, self).present
    end.sort_by do |c|
      c.date
    end
  end

  def card_spend_from_rules
    @card_spend_from_rules ||= account.rules.active.where(
      rule_type: 'card_spend_from_goal', source_type: Card.name
    ).where(
      'effect @> ?', { subaccount_id: id }.to_json
    )
  end

  def cards_that_spend_from
    card_spend_from_rules.map(&:source)
  end

  def touch_account
    account.touch
  end

  def should_touch_account?
    saved_change_to_archived_at? || saved_change_to_balance_in_cents? ||
      saved_change_to_soft_archived_at?
  end

  def generate_onboarding_conversation
    return unless type.in?(%w[Goal BillReserve])

    Conversations::OnboardingConversationCreator.new(
      source: type == BillReserve.name ? Bill.find(bill_id) : self,
      team:,
      subject: case type
               when Goal.name
                 'Welcome to your first goal!'
               when BillReserve.name
                 'Welcome to your first bill!'
               end,
      body: case type
            when Goal.name
              <<~GOAL_MSG.squish
                Teamwork makes the dream work! 🎯 Got a plan
                for this goal? Chat about it right here with
                  everyone, adjust as you go, and cheer each
                  other on.
              GOAL_MSG
            when BillReserve.name
              <<~BILL_MSG.squish
                Look who's here—your first bill! 🎉 Ready to
                tackle it together? You can communicate directly
                on bills to keep everyone on the same page.
              BILL_MSG
            end
    ).process
  end

  def should_generate_onboarding_conversation?
    return false unless type.in?(%w[Goal BillReserve])
    # ensure this is the first subaccount of this type on this team
    return false if account.subaccounts.where.not(id:).where(type:).exists?
    # ensure that no other conversations exist for this subaccount type on this team
    return if Conversation.exists?(source_type: type, team_id: team.id)

    true
  end
end
