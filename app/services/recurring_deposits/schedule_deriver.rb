module RecurringDeposits
  class ScheduleDeriver
    ONETIME = 'onetime'.freeze
    DAILY = 'daily'.freeze
    WEEKLY = 'weekly'.freeze
    EVERY_OTHER_WEEK = 'every_other_week'.freeze
    SEMI_MONTHLY = 'semi_monthly'.freeze
    MONTHLY = 'monthly'.freeze
    QUARTERLY = 'quarterly'.freeze
    SEMI_YEARLY = 'semi_yearly'.freeze
    YEARLY = 'yearly'.freeze
    IRREGULAR = 'irregular'.freeze

    attr_reader :dates
    attr_accessor :frequency

    def initialize(dates:)
      @dates = dates.sort.map(&:to_time)
    end

    def frequency
      return @frequency if @frequency.present?

      @frequency = begin
        return ONETIME if dates.count <= 1

        return DAILY if daily?
        return WEEKLY if weekly?
        return SEMI_MONTHLY if twice_a_month?
        return EVERY_OTHER_WEEK if biweekly?
        return MONTHLY if monthly?
        return QUARTERLY if quarterly?
        return SEMI_YEARLY if semi_yearly?
        return YEARLY if yearly?

        IRREGULAR
      end
    end

    def schedule
      ::RecurringSchedule.new(
        obj:
          OpenStruct.new(
            day_one:,
            day_two:,
            month_one: months.first,
            month_two: months.second,
            frequency:,
            starts_on: starts_on.to_date
          )
      )
    end

    def day_one
      days.first
    end

    def day_two
      days.length > 1 ? days.second : nil
    end

    def earliest_date
      dates.first
    end

    def latest_date
      dates.last
    end

    private

    def days
      @days ||=
        (
          if frequency.in?([WEEKLY, EVERY_OTHER_WEEK])
            # scheduler expects wday as 1-7, not 0-6
            dates.last(2).map { |d| d.wday + 1 }
          else
            dates.last(2).map(&:day)
          end
        ).sort
    end

    def months
      @months ||= dates.last(2).map(&:month).sort
    end

    def starts_on
      dates.last.to_date.to_s
    end

    def twice_a_month?
      return unless biweekly?

      dates
        .each_cons(2)
        .map do |date1, date2|
          days = [date1.day, date2.day]
          days.all? do |day|
            day.between?(1, 4) || day.between?(13, 17) || day.between?(27, 31)
          end
        end
        .all?
    end

    def daily?
      date_distances.count >= 4 &&
        date_distances.all? { |distance| distance.between?(0, 4) }
    end

    def weekly?
      date_distances.all? { |distance| distance.between?(6, 8) }
    end

    def monthly?
      date_distances.all? { |distance| distance.between?(27, 33) }
    end

    def biweekly?
      date_distances.all? { |distance| distance.between?(13, 17) }
    end

    def quarterly?
      date_distances.all? { |distance| distance.between?(80, 100) }
    end

    def semi_yearly?
      date_distances.all? { |distance| distance.between?(170, 190) }
    end

    def yearly?
      date_distances.all? { |distance| distance.between?(350, 370) }
    end

    def date_distances
      @date_distances ||=
        begin
          distances =
            dates
            .each_cons(2)
            .map do |date1, date2|
              # convert to days
              ((date2 - date1) / 60 / 60 / 24).round
            end

          if distances.count > 2
            # find the median & average distances
            median_distance = distances.sort[distances.count / 2]
            average_distance = distances.sum.to_f / distances.count

            # filter out distances that are not within 25% of the median
            filtered =
              distances.filter do |distance|
                distance.between?(
                  median_distance - average_distance * 0.25,
                  median_distance + average_distance * 0.25
                )
              end

            # if more than 50% of the distances are filtered out, then
            # use the original distances
            filtered.count.to_f / distances.count < 0.5 ? distances : filtered
          else
            distances
          end
        end
    end
  end
end
