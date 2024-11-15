# == Schema Information
#
# Table name: paycheck_streams
#
#  id                      :bigint           not null, primary key
#  archived_at             :datetime
#  archiver_type           :string
#  average_amount_in_cents :integer
#  cached_schedule         :jsonb
#  company_desc            :string           not null
#  company_name            :string
#  day_one                 :integer          not null
#  day_two                 :integer
#  first_occurrence_at     :date             not null
#  frequency               :string           not null
#  last_occurrence_at      :date             not null
#  latest_amount_in_cents  :integer
#  name                    :string           not null
#  created_at              :datetime         not null
#  updated_at              :datetime         not null
#  account_id              :bigint           not null
#  archiver_id             :bigint
#  company_external_id     :string           not null
#  owner_id                :bigint
#
# Indexes
#
#  index_paycheck_streams_on_account_id                       (account_id)
#  index_paycheck_streams_on_archived_at                      (archived_at)
#  index_paycheck_streams_on_archiver                         (archiver_type,archiver_id)
#  index_paycheck_streams_on_cached_schedule                  (cached_schedule) USING gin
#  index_paycheck_streams_on_company_and_name_and_account_id  (company_external_id,name,company_name,account_id) UNIQUE
#  index_paycheck_streams_on_owner_id                         (owner_id)
#
class PaycheckStream < ApplicationRecord
  include CachedSchedulable
  AUTOMATABLE_FREQUENCIES = [
    RecurringDeposits::ScheduleDeriver::WEEKLY,
    RecurringDeposits::ScheduleDeriver::EVERY_OTHER_WEEK,
    RecurringDeposits::ScheduleDeriver::SEMI_MONTHLY,
    RecurringDeposits::ScheduleDeriver::MONTHLY
  ].freeze
  validates_presence_of :account_id,
                        :name,
                        :company_desc,
                        :frequency,
                        :day_one,
                        :first_occurrence_at,
                        :last_occurrence_at

  belongs_to :account
  belongs_to :owner, class_name: 'User', optional: true
  belongs_to :archiver, polymorphic: true, optional: true
  has_one :prediction_item, as: :source
  has_many :possible_trans, through: :prediction_item
  has_many :incoming_ach_data
  has_many :trans, through: :incoming_ach_data
  has_many :automations, as: :source

  scope :not_archived, -> { where(archived_at: nil) }
  scope :promoted,
        lambda {
          joins(:automations).merge(Automation.not_deleted.active)
        }
  scope :not_promoted,
        lambda {
          not_archived.where.not(id: promoted.select(:id))
        }
  scope :with_automatable_frequency,
        lambda {
          where(
            frequency: AUTOMATABLE_FREQUENCIES
          )
        }
  after_create :run_predictions
  after_save :refresh_cached_schedule, if: :should_refresh_cached_schedule?

  def self.paychecks_enabled?
    ENV.fetch(
      'PAYCHECK_STREAMS_ENABLED', 'false'
    ) == 'true'
  end

  def eligible_for_automation?
    !archived? && automatable? && !automated?
  end

  def automatable?
    AUTOMATABLE_FREQUENCIES.include?(frequency)
  end

  def automated?
    automations.active.not_deleted.exists?
  end

  def archived?
    archived_at.present?
  end

  def expire!(archiver: nil, skip_notifications: false)
    archive!(archiver:)
    automations.not_deleted.active.map do |a|
      a.expire!(skip_notifications:)
    end
  end

  def archive!(archiver: nil)
    unless archived_at
      update(
        archived_at: Time.current,
        archiver:
      )
    end

    prediction_item&.resolve
  end

  def unarchive!
    update(archived_at: nil, archiver: nil)
    return if automated?

    prediction_item&.unresolve!
  end

  def latest_incoming_ach_datum
    incoming_ach_data.order(effective_date: :desc).first
  end

  def next_occurrence_at
    if latest_incoming_ach_datum&.status == 'pending'
      return latest_incoming_ach_datum.effective_date
    end

    recurring_schedule.date_after(
      date: last_occurrence_at + AutomationInstances::ProcessingQualifier::BUFFER_DAYS.days
    )
  end

  def suggested_automation_name
    "#{company_name.presence || company_desc} (#{owner.present? ? owner.first_name : name})"
  end

  def status_for(date)
    if incoming_ach_data.exists?(effective_date: date)
      incoming_ach_data.find_by(effective_date: date).status
    else
      'not_yet_created'
    end
  end

  def historical_and_upcoming_schedule
    existing_dates = incoming_ach_data
                     .where(effective_date: 1.month.ago.beginning_of_month..2.weeks.from_now)
                     .pluck(:effective_date)
    scheduled_dates = recurring_schedule.list
    (existing_dates | scheduled_dates).sort
  end

  def should_refresh_cached_schedule?
    saved_change_to_first_occurrence_at? ||
      saved_change_to_last_occurrence_at? ||
      saved_change_to_frequency? ||
      saved_change_to_day_one? ||
      saved_change_to_day_two?
  end

  def recurring_schedule
    RecurringSchedule.new(
      obj:
        OpenStruct.new(
          frequency:,
          day_one:,
          day_two:,
          starts_on: first_occurrence_at
        ),
      exclude_today: false,
      use_prior_business_day: false
    )
  end

  def run_predictions
    return unless self.class.paychecks_enabled?
    return if archived? || latest_amount_in_cents.blank? || automated?
    return unless automatable?

    Predictive::PaycheckStreamCreator.new(stream: self).process
  end
end
