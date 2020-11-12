module Activity
  module CheckDeposits
    class PartnerSubmitted < Activity::Base
      EVENT = 'check_deposit_partner_submitted'

      def deposit
        @deposit ||= CheckDeposit.find_by(id: meta['id'])
      end

      def process
        Alert.create(
          user: user,
          title: 'New mobile check submitted.',
          subtitle: 'Your check is pending.',
          event: EVENT,
          expires_at: 5.days.from_now
        )
      end

      def process_async
        process
      end
    end
  end
end
