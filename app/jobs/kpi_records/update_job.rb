# frozen_string_literal: true

module KpiRecords
  class UpdateJob < ActiveJob::Base
    queue_as :low

    def perform(date: Time.now.utc.to_date.to_s, range_type: 'all', scope: nil)
      cohorts = User.distinct(:cohort).pluck(:cohort).compact
      if range_type == 'all'
        KpiRecord::RANGE_TYPES.each do |rt|
          unless rt == 'alltime'
            # dont do alltime for the full user set
            UpdateJob.perform_later(date: date, range_type: rt)
          end
          # for each cohort, do the range time including all time
          cohorts.map do |cohort|
            UpdateJob.perform_later(date: date, range_type: rt, scope: cohort)
          end
        end
      else
        if range_type.in?(KpiRecord::RANGE_TYPES)
          KpiRecord.create_or_update_for(
            date: Date.parse(date), range_type: range_type, scope: scope
          )
        end
      end
    end
  end
end
