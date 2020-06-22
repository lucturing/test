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

  validates_presence_of :goal_type, :nickname, :user_ids, :creator_id

  FREQUENCY_OPTIONS =
    %w[weekly every_other_week semi_monthly monthly semi_yearly yearly] + [nil]
  validates :auto_frequency, inclusion: FREQUENCY_OPTIONS

  scope :active, -> { where(archived_at: nil) }
  scope :archived, -> { where.not(archived_at: nil) }

  def balance_in_cents
    goal_ledger_items.order(created_at: :desc).first&.ending_balance_in_cents ||
      0
  end

  def can_transfer_to?(goal)
    user_ids == goal.user_ids
  end

  def archive!(by:)
    # @todo handle balance transfer to general goal fund
    update(archiver: by, archived_at: Time.now.utc)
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
    return false unless persisted? && funded_perc >= 100
    user_ids.map do |u_id|
      ActivityEvent.create(
        user_id: u_id.to_i,
        event: Activity::Goals::TargetReached::EVENT,
        meta: { id: id }
      )
    end
  end

  def funded_perc
    return 100 if target_amount_in_cents == 0
    ((balance_in_cents.to_f / target_amount_in_cents) * 100).to_i
  end
end
