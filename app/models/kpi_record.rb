# == Schema Information
#
# Table name: kpi_records
#
#  id                                    :bigint           not null, primary key
#  activated_couples                     :integer
#  average_number_of_engaged_days        :integer
#  average_number_of_engaged_days_email  :integer
#  average_number_of_engaged_days_mobile :integer
#  average_number_of_engaged_days_web    :integer
#  cohort_retention                      :jsonb
#  deleted_couples_count                 :integer          default(0)
#  engaged_couples                       :integer
#  fb_paid_activations                   :integer          default(0)
#  fb_paid_impressions                   :integer          default(0)
#  fb_paid_registrations                 :integer          default(0)
#  invited_couples                       :integer
#  not_fb_paid_activations               :integer          default(0)
#  not_fb_paid_impressions               :integer          default(0)
#  not_fb_paid_registrations             :integer          default(0)
#  organic_activations                   :integer          default(0)
#  organic_impressions                   :integer          default(0)
#  organic_registrations                 :integer          default(0)
#  paid_activations                      :integer          default(0)
#  paid_impressions                      :integer          default(0)
#  paid_registrations                    :integer          default(0)
#  range_start_date                      :datetime
#  range_type                            :string
#  referral_general_activated            :integer          default(0)
#  referral_general_claimed              :integer          default(0)
#  referral_invites_activated            :integer          default(0)
#  referral_invites_claimed              :integer          default(0)
#  referral_invites_sent                 :integer          default(0)
#  registered_couples                    :integer
#  retained_couples                      :integer
#  retained_couples_email                :integer
#  retained_couples_mobile               :integer
#  retained_couples_web                  :integer
#  two_partner_couples                   :integer
#  created_at                            :datetime         not null
#  updated_at                            :datetime         not null
#
# Indexes
#
#  index_kpi_records_on_range_type_and_range_start_date  (range_type,range_start_date)
#
class KpiRecord < ApplicationRecord
  RANGE_TYPES = %w[month day alltime]
  TZ_CODE = 'Pacific Time (US & Canada)'

  def self.adjusted_date_for_range(date:, range_type:)
    range_start =
      if range_type == 'month'
        date.beginning_of_month
      elsif range_type == 'day'
        date.beginning_of_day
      elsif range_type == 'alltime'
        DateTime.parse('01-01-2020').beginning_of_day
      end

    range_start =
      DateTime.parse(
        "#{range_start.year}-#{range_start.month}-#{range_start.day} 00:00 #{
          TZ_CODE
        }"
      ).in_time_zone('UTC')
  end

  def self.create_or_update_for(date:, range_type:, scope: nil)
    range_start = adjusted_date_for_range(date: date, range_type: range_type)

    record =
      find_by(range_start: range_start, range_type: range_type, scope: scope) ||
        create(range_start: range_start, range_type: range_type, scope: scope)
    record.update_data
    record
  end

  def aggregator
    @aggregator ||=
      if scope
        Kpis::CohortEngagementData.new(
          range_start: range_start, range_end: range_end, cohort: scope
        )
      else
        Kpis::DashboardData.new(range_start: range_start, range_end: range_end)
      end
  end

  def update_data
    update(data: aggregator.present)
  end

  def range_end
    @range_end =
      if range_type == 'day'
        range_start + 1.day - 1.second
      elsif range_type == 'month'
        range_start + 1.month - 1.second
      elsif range_type == 'alltime'
        range_start + 2.years - 1.second
      else
        range_start
      end.in_time_zone('UTC')
  end

  def presenter
    obj =
      scope.nil? ? KpiRecords::DashboardPresenter : KpiRecords::CohortPresenter
    obj.new(record: self)
  end

  def last_sibling
    return nil if range_type == 'alltime'
    return @last_sibling if @last_sibling
    modifier = range_type == 'month' ? 1.month : 1.day
    return nil unless modifier
    @last_sibling =
      KpiRecord.find_by(
        range_start: (range_start - modifier),
        scope: scope,
        range_type: range_type
      )
  end
end
