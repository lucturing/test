# == Schema Information
#
# Table name: paychecks
#
#  id                       :bigint           not null, primary key
#  activated_at             :datetime
#  amount_in_cents          :integer
#  day_one                  :integer          not null
#  day_two                  :integer
#  deleted_at               :datetime
#  deleter_type             :string
#  frequency                :string           not null
#  name                     :string
#  starts_on                :date
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  account_id               :bigint           not null
#  creator_id               :bigint           not null
#  deleter_id               :integer
#  owner_id                 :bigint
#  recurring_item_stream_id :integer
#
# Indexes
#
#  index_paychecks_on_account_id                (account_id)
#  index_paychecks_on_creator_id                (creator_id)
#  index_paychecks_on_deleted_at                (deleted_at)
#  index_paychecks_on_owner_id                  (owner_id)
#  index_paychecks_on_recurring_item_stream_id  (recurring_item_stream_id)
#
# Foreign Keys
#
#  fk_rails_...  (account_id => accounts.id)
#  fk_rails_...  (creator_id => users.id)
#  fk_rails_...  (owner_id => users.id)
#
class Paycheck < ApplicationRecord
  belongs_to :account
  has_one :team, through: :account
  belongs_to :creator, class_name: 'User'
  belongs_to :owner, class_name: 'User', optional: true
  belongs_to :deleter, polymorphic: true, optional: true
  belongs_to :recurring_item_stream, optional: true

  has_many :paycheck_rules, dependent: :destroy
  has_many :payday_instances, dependent: :destroy

  scope :not_deleted, -> { where(deleted_at: nil) }
  scope :deleted, -> { where.not(deleted_at: nil) }
  scope :active, -> { where.not(activated_at: nil) }

  after_save :ensure_rules_are_deleted, if: :saved_change_to_deleted_at?
  after_save :handle_payday_instances, if: :should_update_payday_instances?
  after_save :run_predictions, if: :should_run_predictions?
  after_save :notify_team, if: :saved_change_to_activated_at?

  validates :name, :frequency, :day_one, :creator_id, presence: true

  validates :amount_in_cents,
            presence: true,
            numericality: {
              greater_than_or_equal_to: 0
            }

  def active?
    activated_at? && !deleted?
  end

  def deleted?
    deleted_at.present?
  end

  def deactivate!
    update!(activated_at: nil)
  end

  def ensure_rules_are_deleted
    return unless deleted?

    paycheck_rules.active.map do |rule|
      PaycheckRules::Destroyer.new(paycheck_rule: rule, editor: deleter).process
    end
  end

  def handle_payday_instances
    if active?
      paycheck_rules.map(&:create_payday_instances)
    elsif !deleted? && !active?
      payday_instances.upcoming.update_all(status: PaydayInstance::CANCELED)
    end
  end

  def derived_schedule_dates
    schedule_calc.list.map { |d| d.to_date }
  end

  def next_predicted_date
    payday_instances.pending.unprocessed.minimum(:process_on) ||
      schedule_calc.next_date
  end

  def schedule_calc
    RecurringSchedule.new(
      obj:
        OpenStruct.new(
          frequency: frequency,
          day_one: day_one,
          day_two: day_two,
          starts_on: starts_on
        ),
      exclude_today: true,
      use_prior_business_day: true
    )
  end

  def should_update_payday_instances?
    saved_change_to_activated_at? || saved_change_to_amount_in_cents? ||
      saved_change_to_day_one? || saved_change_to_day_two? ||
      saved_change_to_deleted_at?
  end

  def should_run_predictions?
    return unless active?
    saved_change_to_activated_at? || saved_change_to_amount_in_cents? ||
      saved_change_to_day_one? || saved_change_to_day_two? ||
      saved_change_to_name? || saved_change_to_deleted_at? ||
      saved_change_to_recurring_item_stream_id?
  end

  def run_predictions
    payday_instances.pending.unprocessed.each(&:run_predictions)
  end

  def notify_team
    return unless active?

    account
      .team
      .members
      .map do |user|
        next if user.id == creator.id
        ActivityEvent.create(
          user: user,
          event: Activity::AutomationPlus::PaycheckRuleCreated::EVENT,
          meta: {
            async: true,
            paycheck_id: id,
            team_id: account.team.id
          }
        )
      end
  end
end
