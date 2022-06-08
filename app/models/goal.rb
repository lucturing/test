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

class Goal < Subaccount
  include FeatureAdoptionLevelable

  alias_attribute :goal_type, :purpose
  has_one :conversation, as: :source
  has_many :comments, through: :conversation

  after_create :dismiss_better_together_alert

  FILTER_TYPES = %w[all active hard soft]

  after_save :update_funding_options
  after_create :update_autosave_after_completed

  def update_feature_adoption_level?
    saved_change_to_id?
  end

  def dismiss_better_together_alert
    return if account.goals.count > 1
    Alert
      .where(
        user: account.user_ids,
        event: Activity::Goals::CreateFirstGoal::EVENT
      )
      .map(&:dismiss!)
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

  def update_autosave_after_completed
    if target_date.blank? && target_amount_in_cents.blank?
      update(autosave_after_completed: true)
    end
  end
end
