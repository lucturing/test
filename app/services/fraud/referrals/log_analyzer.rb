module Fraud
  module Referrals
    class LogAnalyzer
      def initialize(log)
        @log = log
        detect_fraud
      end

      def process
        if hard_flag?
          log.flag(level: :high_risk)
        elsif soft_flag?
          log.flag(level: :medium_risk)
        else
          log.flag(level: :low_risk)
        end
      end

      def hard_flag?
        false
      end

      def soft_flag?
        false
      end

      private

      attr_reader :log

      def detect_fraud
        # detect hard lock conditions
        # if no hard fraud, look for soft lock conditions
        # detect soft lock conditions
      end
    end
  end
end
