module Banks
  class Zeta
    TZ = 'Eastern Time (US & Canada)'
    DB_TZ = 'America/New_York'

    class << self
      def todays_start_of_business
        Time.current.in_time_zone(TZ).beginning_of_day
      end

      def tomorrows_start_of_business
        todays_start_of_business + 1.day
      end

      def todays_end_of_business
        todays_start_of_business.end_of_day
      end

      def tomorrows_end_of_business
        tomorrows_start_of_business + 1.day
      end

      def start_of_business_on(date)
        date.in_time_zone(TZ).beginning_of_day
      end

      def end_of_business_on(date)
        date.in_time_zone(TZ).end_of_day
      end
    end
  end
end
