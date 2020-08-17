# frozen_string_literal: true

module KpiRecords
  class UpdateJob < ActiveJob::Base
    queue_as :low

    def perform(date: Time.now.utc.to_date.to_s, range_type: 'all')
      if range_type == 'all'
        range_types =
          KpiRecord::RANGE_TYPES.each do |rt|
            UpdateJob.perform_later(date: date, range_type: rt)
          end
      else
        if range_type.in?(KpiRecord::RANGE_TYPES)
          Updater.new(range_type: range_type, date: Date.parse(date)).process
        end
      end
    end
  end
end
