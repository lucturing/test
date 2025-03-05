# == Schema Information
#
# Table name: automations
#
#  id                          :bigint           not null, primary key
#  activated_at                :datetime
#  amount_in_cents             :integer
#  cached_schedule             :jsonb
#  day_one                     :integer          not null
#  day_two                     :integer
#  deleted_at                  :datetime
#  deleted_by_feature_disabler :boolean          default(FALSE), not null
#  deleter_type                :string
#  disbursement_strategy       :string           default("user_defined"), not null
#  fallback_to_ats             :boolean          default(FALSE), not null
#  frequency                   :string           not null
#  name                        :string
#  source_type                 :string
#  starts_on                   :date
#  type                        :string           default("Paycheck"), not null
#  created_at                  :datetime         not null
#  updated_at                  :datetime         not null
#  account_id                  :bigint           not null
#  creator_id                  :bigint           not null
#  deleter_id                  :integer
#  owner_id                    :bigint
#  recurring_item_stream_id    :integer
#  source_id                   :bigint
#
# Indexes
#
#  index_automations_on_account_id                 (account_id)
#  index_automations_on_cached_schedule            (cached_schedule) USING gin
#  index_automations_on_creator_id                 (creator_id)
#  index_automations_on_deleted_at                 (deleted_at)
#  index_automations_on_owner_id                   (owner_id)
#  index_automations_on_recurring_item_stream_id   (recurring_item_stream_id)
#  index_automations_on_source_type_and_source_id  (source_type,source_id)
#  index_automations_on_type                       (type)
#
# Foreign Keys
#
#  fk_rails_...  (account_id => accounts.id)
#  fk_rails_...  (creator_id => users.id)
#  fk_rails_...  (owner_id => users.id)
#
class Automation < ApplicationRecord
  include CachedSchedulable
  USER_DEFINED = 'user_defined'.freeze
  LUNCH_LADY = 'lunchlady'.freeze

  enum disbursement_strategy: {
    user_defined: USER_DEFINED,
    lunchlady: LUNCH_LADY
  }

  belongs_to :account
  has_one :team, through: :account
  belongs_to :creator, class_name: 'User'
  belongs_to :owner, class_name: 'User', optional: true
  belongs_to :deleter, polymorphic: true, optional: true
  belongs_to :recurring_item_stream, optional: true
  belongs_to :source, polymorphic: true, optional: true

  has_many :automation_rules, dependent: :destroy
  has_many :automation_rule_disbursements,
           through: :automation_rules,
           class_name: 'AutomationDisbursement',
           source: :automation_disbursements do
    def targeting(subaccount)
      find_by(target: subaccount)
    end
  end

  has_many :automation_instances, dependent: :destroy
  has_many :automation_instance_disbursements,
           through: :automation_instances,
           class_name: 'AutomationDisbursement',
           source: :automation_disbursements
  has_many :trans, through: :automation_instances, source: :tran

  scope :not_deleted, -> { where(deleted_at: nil) }
  scope :deleted, -> { where.not(deleted_at: nil) }
  scope :active, -> { where.not(activated_at: nil) }
  scope :paychecks, -> { where(type: Paycheck.name) }
  scope :recurring_deposits, -> { where(type: RecurringDeposit.name) }

  after_save :handle_automation_instances,
             if: :should_update_automation_instances?
  after_save :run_predictions, if: :should_run_predictions?
  after_save :refresh_cached_schedule, if: :should_refresh_cached_schedule?
  after_save :notify_team, if: :saved_change_to_activated_at?
  after_save :ensure_rules_are_deleted, if: :saved_change_to_deleted_at?
  after_save :update_bill_reserve_onboarding_status,
             if: :should_update_bill_reserve_onboarding_status?

  validates :name, :frequency, :day_one, :creator_id, presence: true

  validates :amount_in_cents,
            presence: true,
            numericality: {
              greater_than_or_equal_to: 0
            }

  def self.targeting(target)
    joins(:automation_rule_disbursements)
      .where(automation_rule_disbursements: { target: })
      .distinct
  end

  def overallocated?
    @overallocated ||= begin
      return false if !active? || next_unprocessed_instance.blank?

      ::Automations::Preview.new(
        automation_instance: next_unprocessed_instance,
        available_amount_in_cents: Float::INFINITY
      ).total_disbursement_amount > amount_in_cents
    end
  end

  def status_for(date)
    instance_for(date)&.status ||
      'not_yet_created'
  end

  def instance_for(date)
    automation_instances
      .not_canceled
      .find_by(process_on: date)
  end

  def set_default_disbursement_strategy
    return if disbursement_strategy.present?

    assign_attributes(disbursement_strategy: USER_DEFINED)
  end

  def child_automations
    ::Automation.not_deleted.active.where(source: automation_rule_disbursements)
  end

  def active?
    activated_at? && !deleted?
  end

  def deleted?
    deleted_at.present?
  end

  def paycheck?
    type == Paycheck.name
  end

  def recurring_deposit?
    type == RecurringDeposit.name
  end

  def expire!(skip_notifications: false)
    deactivate!
    return if skip_notifications

    account.owners.each do |user|
      ActivityEvent.create(
        event: Activity::AutomationPlus::AutomationExpired::EVENT,
        user:,
        meta: {
          async: true,
          automation_id: id,
          team_id: account.team.id
        }
      )
    end
  end

  def deactivate!
    update!(activated_at: nil)
    account.users.each do |user|
      user.update_bill_reserve_onboarding_status(account)
    end
    account.instrument_update
  end

  def ensure_rules_are_deleted
    return unless deleted?

    automation_rules.active.map do |rule|
      AutomationRules::Destroyer.new(automation_rule: rule, editor: deleter)
                                .process
    end
  end

  def handle_automation_instances
    if active?
      automation_rules.map(&:create_automation_instances)
    elsif !deleted? && !active?
      automation_instances.upcoming.update_all(
        status: AutomationInstance::CANCELED,
        updated_at: Time.current
      )
    end
  end

  def historical_and_upcoming_schedule
    existing_dates = automation_instances.not_canceled.where(
      'process_on >= ?',
      1.month.ago.beginning_of_month
    ).pluck(:process_on).map do |d|
      d.to_date
    end
    scheduled_dates = derived_schedule_dates(force_include_today: true)
    (existing_dates | scheduled_dates).sort
  end

  def derived_schedule_dates(force_include_today: false)
    (force_include_today ? schedule_calc_including_today : schedule_calc)
      .list(
        # need to have a long enough range in case there are yearly bills and one gets skipped
        limit: 2.years.from_now
      )
      .map { |d| d.to_date }
  end

  def derived_completion_dates
    if source.is_a?(RecurringTransfer) && source.ach_pull?
      derived_schedule_dates.map do |date|
        BankingDaysFrom.new(from: date, days_to_add: 2, historical: true)
                       .calculate
      end
    else
      derived_schedule_dates
    end
  end

  def next_unprocessed_instance
    @next_unprocessed_instance ||= automation_instances.pending.unprocessed.order(:process_on).first
  end

  def next_amount_in_cents_for_target(subaccount)
    next_unprocessed_instance
      &.automation_disbursements
      &.targeting(subaccount)
      &.amount_in_cents ||
      automation_rule_disbursements
        .targeting(subaccount)
        &.amount_in_cents ||
      0
  end

  def next_predicted_date
    automation_instances.pending.unprocessed.minimum(:process_on) ||
      schedule_calc.next_date
  end

  def last_uncanceled_process_date
    automation_instances.not_canceled.maximum(:process_on)
  end

  def schedule_calc
    RecurringSchedule.new(
      obj:
        OpenStruct.new(
          frequency:,
          day_one:,
          day_two:,
          starts_on: starts_on_adjusted_for_business_days
        ),
      exclude_today: schedule_editable?,
      use_prior_business_day: schedule_editable?
    )
  end

  # special usecase. See DisbursementCalculators::BillRecommendation
  def schedule_calc_including_today
    RecurringSchedule.new(
      obj:
        OpenStruct.new(
          frequency:,
          day_one:,
          day_two:,
          starts_on: starts_on_adjusted_for_business_days
        ),
      exclude_today: false,
      use_prior_business_day: schedule_editable?
    )
  end

  def starts_on_adjusted_for_business_days
    return starts_on unless runs_on_business_days_only?

    @starts_on_adjusted_for_business_days ||=
      begin
        d = starts_on
        d -= 1.day while d.on_weekend? || d.bank_holiday?
        d
      end
  end

  def schedule_editable?
    runs_on_business_days_only? ||
      !source_type.in?([AutomationDisbursement.name])
  end

  def runs_on_business_days_only?
    type == Paycheck.name
  end

  def should_update_bill_reserve_onboarding_status?
    saved_change_to_deleted_at? || saved_change_to_frequency? ||
      saved_change_to_activated_at?
  end

  def update_bill_reserve_onboarding_status
    account.users.each do |user|
      user.update_bill_reserve_onboarding_status(account)
    end
  end

  def should_update_automation_instances?
    saved_change_to_activated_at? || saved_change_to_amount_in_cents? ||
      saved_change_to_day_one? || saved_change_to_day_two? ||
      saved_change_to_deleted_at?
  end

  def should_run_predictions?
    return unless active?

    saved_change_to_activated_at? || saved_change_to_amount_in_cents? ||
      saved_change_to_day_one? || saved_change_to_day_two? ||
      saved_change_to_name? || saved_change_to_deleted_at? ||
      saved_change_to_recurring_item_stream_id? || saved_change_to_source_id? ||
      saved_change_to_source_type?
  end

  def should_refresh_cached_schedule?
    saved_change_to_activated_at? || saved_change_to_starts_on? ||
      saved_change_to_frequency? || saved_change_to_day_one? ||
      saved_change_to_day_two?
  end

  def run_predictions
    automation_instances.pending.unprocessed.each(&:run_predictions)

    account.instrument_update
  end

  def notify_team
    return unless active?

    account
      .team
      .members
      .map do |user|
        next if user.id == creator.id

        ActivityEvent.create(
          user:,
          event: Activity::AutomationPlus::AutomationRuleCreated::EVENT,
          meta: {
            async: true,
            automation_id: id,
            team_id: account.team.id
          }
        )
      end
  end
end
