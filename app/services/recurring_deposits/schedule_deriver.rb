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

    def initialize(dates:)
      @dates = dates.sort.map(&:to_time)
    end

    def frequency
      return ONETIME if dates.count <= 1

      return DAILY if daily?
      return WEEKLY if weekly?
      return SEMI_MONTHLY if twice_a_month?
      return EVERY_OTHER_WEEK if biweekly?
      return SEMI_MONTHLY if twice_a_month_off_schedule?
      return MONTHLY if monthly?
      return QUARTERLY if quarterly?
      return SEMI_YEARLY if semi_yearly?
      return YEARLY if yearly?

      IRREGULAR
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

    def twice_a_month_off_schedule?
      # Detects any other pattern of twice a month
      # e.g. 10th & 25th, 5th & 20th, 1st & 18th etc

      # Map each monthly date to the day of the month
      freq_mapping = dates.each_with_object({}) do |date, memo|
        memo[date.day] ||= 0
        memo[date.day] += 1
      end

      # get most common repeating day(s)
      most_common, second_most_common = freq_mapping
                                        .max_by(2) { |_, v| v }
                                        .map(&:first)
      normalized_freq_mapping = freq_mapping.each_with_object({}) do |(day, count), memo|
        if day.in?((most_common - 3)..(most_common + 3))
          memo[most_common] ||= 0
          memo[most_common] += count
        elsif day.in?((second_most_common - 2)..(second_most_common + 2))
          memo[second_most_common] ||= 0
          memo[second_most_common] += count
        else
          memo[day] = count
        end
      end

      return unless normalized_freq_mapping.keys.count == 2

      @days = normalized_freq_mapping.keys.sort
      true
    end

    def twice_a_month?
      #  This detects the 1st and 15th of the month or the 15th and the last day of the month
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
