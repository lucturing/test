module Resolvers
  module Admin
    class KpiRecords < BaseResolver
      argument :range_type, String, required: false
      argument :date, String, required: false
      argument :cohort, String, required: false

      type [Types::KpiRecordType], null: true

      def resolve(range_type: 'all', date: Date.current.to_s, cohort: nil)
        return KpiRecord.none unless current_admin

        queryable_ranges = records = []
        (range_type == 'all' ? KpiRecord::RANGE_TYPES : [range_type])
          .map do |range|
          range_start =
            KpiRecord.adjusted_date_for_range(
              range_type: range,
              date: DateTime.parse(date)
            )
          records <<
            KpiRecord.where(
              range_start: range_start,
              range_type: range,
              scope: cohort
            )
        end
        records.flatten.map { |r| r.presenter.present }
      end
    end
  end
end
