module Resolvers
  class RecurringSchedule < BaseResolver
    argument :day_one, Integer, required: true
    argument :day_two, Integer, required: false
    argument :month_one, Integer, required: false
    argument :month_two, Integer, required: false
    argument :frequency, String, required: true
    argument :starts_on, String, required: false
    argument :stops_on, String, required: false

    type [GraphQL::Types::ISO8601Date], null: true

    def resolve(
      day_one:,
      day_two: nil,
      month_one: nil,
      month_two: nil,
      frequency: nil,
      starts_on: Date.today.iso8601,
      stops_on: nil
    )
      set =
        ::RecurringSchedule
          .new(
            obj:
              OpenStruct.new(
                day_one: day_one,
                day_two: day_two,
                month_one: month_one,
                month_two: month_two,
                frequency: frequency,
                starts_on: Date.parse(starts_on)
              )
          )
          .list(limit: stops_on ? Date.parse(stops_on) : nil)
          .sort

      set = set.reject { |d| d >= Date.parse(stops_on) }.sort if stops_on

      set
    end
  end
end
