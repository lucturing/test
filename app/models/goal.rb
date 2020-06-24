# == Schema Information
#
# Table name: goals
#
#  id                     :bigint           not null, primary key
#  archived_at            :datetime
#  auto_amount_in_cents   :integer          default(0), not null
#  auto_day_one           :integer
#  auto_day_two           :integer
#  auto_frequency         :string
#  auto_month_one         :integer
#  auto_month_two         :integer
#  auto_source_type       :string
#  auto_start_date        :date
#  autosave               :boolean          default(FALSE), not null
#  completed_at           :datetime
#  goal_type              :string           not null
#  nickname               :string           not null
#  target_amount_in_cents :integer          not null
#  target_date            :date
#  user_ids               :text             default([]), not null, is an Array
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#  archiver_id            :integer
#  auto_source_id         :integer
#  creator_id             :integer          not null
#
# Indexes
#
#  index_goals_on_auto_start_date                             (auto_start_date)
#  index_goals_on_autosave_and_auto_day_one_and_auto_day_two  (autosave,auto_day_one,auto_day_two)
#  index_goals_on_completed_at                                (completed_at)
#  index_goals_on_target_date                                 (target_date)
#  index_goals_on_user_ids                                    (user_ids) USING gin
#

class Goal < ApplicationRecord
  belongs_to :creator, class_name: 'User'
  belongs_to :archiver, class_name: 'User', optional: true
  belongs_to :auto_source, class_name: 'Account', optional: true
  has_many :goal_ledger_items
  has_one :conversation, as: :source
  has_many :comments, through: :conversation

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

  def can_be_commented_on_by?(user)
    user_ids.map(&:to_s).include?(user.id.to_s)
  end

  def convo_title
    nickname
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
