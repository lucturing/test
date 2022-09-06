module Risk
  module UserScorer
    class TotalCalculator
      attr_reader :scores

      def initialize(scores:)
        @scores = OpenStruct.new(scores)
      end

      def total
        return @total if @total
        v = 0
        if scores.phone_number_score == 1 && scores.email_score == 1
          v += 1
        elsif scores.phone_number_score == 1 || scores.email_score == 1
          v += 2
        else
          v += 3
        end
        v += scores.account_age_score
        v += scores.id_analytics_score
        v += scores.socure_30_score
        v += scores.sardine_user_score

        if scores.reason_code_score == 0
          v += 1
        else
          v += scores.reason_code_score
        end

        if scores.dispute_count <= 1
          v += 1
        elsif scores.dispute_count == 2
          v += 2
        else
          v += scores.dispute_count
        end

        @total = v
      end

      def risk
        if total <= 10
          'low'
        elsif total <= 15
          'medium'
        else
          'high'
        end
      end
    end
  end
end
