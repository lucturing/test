# frozen_string_literal: true

module KpiRecords
  class UpdateJob < ActiveJob::Base
    queue_as :low

    def perform(date: Time.now.utc.to_date.to_s, range_type: 'all', scope: nil)
      if range_type == 'all'
        range_types =
          KpiRecord::RANGE_TYPES.each do |rt|
            UpdateJob.perform_later(date: date, range_type: rt)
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
