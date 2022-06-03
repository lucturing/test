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
#  positions                    :jsonb            not null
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
  belongs_to :creator, class_name: 'User'
  belongs_to :archiver, class_name: 'User', optional: true
  belongs_to :account
  has_one :team, through: :account
  has_many :users, through: :account
  belongs_to :auto_source, class_name: 'Account', optional: true
  has_many :ledger_items
  has_one :conversation, as: :source
  has_many :comments, through: :conversation
  has_many :incoming_recurring_transfers,
           class_name: 'RecurringTransfer',
           as: :to

  validates_presence_of :purpose, :nickname, :creator_id

  scope :goal, -> { where(type: 'Goal') }
  scope :active, -> { where(archived_at: nil, soft_archived_at: nil) }
  scope :archived, -> { where.not(archived_at: nil) }
  scope :soft_archived,
        -> { where(archived_at: nil).where.not(soft_archived_at: nil) }

  after_save :update_funding_options
  after_create :update_autosave_after_completed

  delegate :bank_client, :external_id, to: :account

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

  def can_transfer_to?(obj)
    goal_user_ids = user_ids.map(&:to_s)
    obj_user_ids = obj.user_ids.map(&:to_s)
    goal_user_ids.to_set == obj_user_ids.to_set
  end

  def can_be_commented_on_by?(user)
    user_ids.map(&:to_s).include?(user.id.to_s)
  end

  def convo_title
    nickname
  end

  def completed?
    completed_at.present?
  end

  def mark_complete
    update(completed_at: Time.now.utc)
  end

  def mark_incomplete
    update(completed_at: nil)
  end

  def notify_owners_of_target_reached
    unless persisted? && target_amount_in_cents.to_i > 0 && funded_perc >= 100
      return false
    end
    user_ids.map do |u_id|
      ActivityEvent.create(
        user_id: u_id.to_i,
        event: Activity::Goals::TargetReached::EVENT,
        meta: {
          id: id
        }
      )
    end
  end

  def funded_perc
    return 100 if target_amount_in_cents.to_i == 0
    ((balance_in_cents.to_f / target_amount_in_cents) * 100).to_i
  end

  def trigger_funding_level_check
    return false if target_amount_in_cents.to_i == 0
    if funded_perc >= 100
      # inline
      Goals::FundingNotifierJob.new.perform(id: id)
    elsif funded_perc >= 25
      # async
      Goals::FundingNotifierJob.perform_later(id: id)
    end
  end

  def update_funding_options
    attr_names = %i[purpose emoji nickname balance_in_cents archived_at]
    if attr_names.any? { |attr| saved_change_to_attribute?(attr) }
      account.users.map do |user|
        Notifications::Event.instrument(
          Notifications::Event::FUNDING_OPTIONS_UPDATED,
          account_id: account_id,
          user_id: user.id,
          async?: true
        )
      end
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

  def update_autosave_after_completed
    if target_date.blank? && target_amount_in_cents.blank?
      update(autosave_after_completed: true)
    end
  end
end
