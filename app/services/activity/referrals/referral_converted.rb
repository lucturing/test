module Activity
  module Referrals
    class ReferralConverted < Activity::Base
      include ApplicationHelper

      EVENT = 'referral_converted'

      def process; end

      def process_async
        process
      end

      private
    end
  end
end
