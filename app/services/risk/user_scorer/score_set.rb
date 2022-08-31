module Risk
  module UserScorer
    class ScoreSet
      attr_reader :user

      def initialize(user:)
        @user = user
      end

      # keys in this array should match to the field name
      # on the user_risk_score model
      def scores
        @scores ||=
          {
            account_age_group: account_age_group,
            dispute_count: dispute_count,
            id_analytics_score: id_analytics_score,
            phone_number_score: phone_number_score,
            reason_code_score: reason_code_score,
            sardine_user_score: sardine_user_score,
            socure_30_score: socure_30_score
          }
      end

      def account_age_group
        true
      end

      def dispute_count
        true
      end

      def id_analytics_score
        true
      end

      def phone_number_score
        true
      end

      def reason_code_score
        true
      end

      def sardine_user_score
        true
      end

      def socure_30_score
        true
      end
    end
  end
end
