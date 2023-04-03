module RecurringItemStreams
  module PaycheckQualifiers
    class Base
      attr_reader :trans, :dates

      def initialize(trans:)
        @trans = trans.sort_by(&:occurred_at)
        @dates = trans.map(&:occurred_at).map(&:to_date).sort.uniq
      end

      def adjust_for_banking_days(date)
        d = date
        d -= 1.day while d.on_weekend? || d.bank_holiday?
        d
      end

      def day_distribution
        return @dist if @dist
        dist = Hash.new(0)
        dates
          .map(&:day)
          .map { |d| dist.has_key?(d) ? dist[d] += 1 : dist[d] = 1 }

        @dist = dist.sort_by { |k, v| -v }.to_h
      end
    end
  end
end
