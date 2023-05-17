module Risk
  module UserScorer
    class Upserter
      attr_reader :user, :risk_score

      def initialize(user:)
        @user = user
        @risk_score = user.user_risk_score || user.create_user_risk_score
      end

      def process
        return unless scores_to_update.keys.present?

        scores_to_update.map { |attr, val| risk_score[attr] = val }
        old_total = risk_score.total
        risk_score.total = total_calc.total
        risk_score.risk = total_calc.risk

        if risk_score.save
          SystemLog.create(
            event: 'user_risk_score_updated',
            message: 'UserRiskScore was updated',
            source: user,
            data: {
              old_total: old_total,
              new_total: risk_score.total,
              changeset: scores_to_update
            }
          )
        else
          ErrorLog.create(
            message: 'UserRiskScore could not be updated',
            location: "#{self.class}#process",
            source: user,
            data: scores_to_update
          )
        end
      end

      def scores_to_update
        @scores_to_update ||=
          scores.select { |attr, val| risk_score.send(attr) != val }
      end

      def scores
        @scores ||= ScoreSet.new(user: user).scores
      end

      def total_calc
        @total_calc ||= TotalCalculator.new(scores: scores)
      end
    end
  end
end
