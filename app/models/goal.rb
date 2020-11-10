# == Schema Information
#
# Table name: goals
#
#  id                                :bigint           not null, primary key
#  additional_data                   :jsonb            not null
#  goal_type                         :string           not null
#  initial_target_date               :datetime         not null
#  monthly_contribution_in_cents     :bigint           default(0), not null
#  monthly_contribution_shared_split :float
#  name                              :string           not null
#  ownership                         :string           default("personal"), not null
#  primary_contribution_in_cents     :bigint           default(0), not null
#  secondary_contribution_in_cents   :bigint
#  target_accounts                   :string
#  target_amount_in_cents            :bigint           default(0), not null
#  user_ids                          :text             default([]), not null, is an Array
#  visibility                        :string           default("private"), not null
#  created_at                        :datetime         not null
#  updated_at                        :datetime         not null
#
# Indexes
#
#  index_goals_on_goal_type   (goal_type)
#  index_goals_on_ownership   (ownership)
#  index_goals_on_user_ids    (user_ids)
#  index_goals_on_visibility  (visibility)
#

class Goal < ApplicationRecord
  belongs_to :creator, class_name: 'User'
  belongs_to :archiver, class_name: 'User', optional: true
  belongs_to :auto_source, class_name: 'Account', optional: true
  has_many :goal_ledger_items
  has_one :conversation, as: :source
  has_many :comments, through: :conversation
  has_many :incoming_recurring_transfers,
           class_name: 'RecurringTransfer', as: :to

  validates_presence_of :goal_type, :nickname, :user_ids, :creator_id

  scope :active, -> { where(archived_at: nil) }
  scope :archived, -> { where.not(archived_at: nil) }

  def users
    User.where(id: user_ids.map(&:to_i))
  end

  def balance_in_cents
    goal_ledger_items.order(created_at: :desc).first&.ending_balance_in_cents ||
      0
  end

  def can_transfer_to?(obj)
    ids_freq = Hash.new(0)
    user_ids.map(&:to_s).map { |v| ids_freq[v] += 1 }
    obj_ids_freq = Hash.new(0)
    obj.user_ids.map(&:to_s).map { |v| obj_ids_freq[v] += 1 }
    ids_freq == obj_ids_freq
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
        meta: { id: id }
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
end
