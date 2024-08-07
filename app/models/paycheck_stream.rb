# == Schema Information
#
# Table name: paycheck_streams
#
#  id                  :bigint           not null, primary key
#  archived_at         :datetime
#  company_desc        :string           not null
#  company_name        :string
#  day_one             :integer          not null
#  day_two             :integer
#  first_occurrence_at :date             not null
#  frequency           :string           not null
#  last_occurrence_at  :date             not null
#  name                :string           not null
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#  account_id          :bigint           not null
#  company_external_id :string           not null
#  owner_id            :bigint
#
# Indexes
#
#  index_paycheck_streams_on_account_id                          (account_id)
#  index_paycheck_streams_on_archived_at                         (archived_at)
#  index_paycheck_streams_on_company_id_and_name_and_account_id  (company_external_id,name,account_id) UNIQUE
#  index_paycheck_streams_on_owner_id                            (owner_id)
#
class PaycheckStream < ApplicationRecord
  belongs_to :account
  belongs_to :owner, class_name: 'User', optional: true

  has_many :incoming_ach_data
  has_many :trans, through: :incoming_ach_data
  has_many :automations, as: :source

  scope :not_archived, -> { where(archived_at: nil) }
  scope :promoted, -> { joins(:automations) }
  scope :not_promoted, lambda {
                         left_joins(:automations)
                           .where(automations: {
                                    id: nil, activated_at: nil
                                  }).or(
                                    where(automations: { deleted_at: nil })
                                  )
                       }

  # TODO: store in DB
  # latest amount in cents
  # average_amount_in_cents
  # archiver type & id

  def average_amount_in_cents
    incoming_ach_data.average(:amount_in_cents).to_i
  end

  def latest_amount_in_cents
    latest_incoming_ach_datum&.amount_in_cents
  end

  def latest_incoming_ach_datum
    incoming_ach_data.order(effective_date: :desc).first
  end

  def next_occurrence_at
    if latest_incoming_ach_datum&.status == 'pending'
      return latest_incoming_ach_datum.effective_date
    end

    recurring_schedule.date_after(date: last_occurrence_at)
  end

  def suggested_automation_name
    "#{company_name.presence || company_desc} (#{name})"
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

  validates_presence_of :account_id,
                        :name,
                        :company_desc,
                        :frequency,
                        :day_one,
                        :first_occurrence_at,
                        :last_occurrence_at
end
