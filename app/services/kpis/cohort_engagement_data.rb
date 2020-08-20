module Kpis
  class CohortEngagementData
    attr_reader :range_start, :range_end, :range_type, :cohort

    def initialize(cohort:, range_start: nil, range_end: nil, range_type: nil)
      @range_start = range_start
      @range_end = range_end
      @range_type = range_type
      @cohort = cohort
    end

    def present
      {}
    end
  end
end
