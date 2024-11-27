module Activity
  module IncomingAchData
    class Failed < Activity::Base
      include ApplicationHelper
      EVENT = 'incoming_ach_data_failed'

      def iad
        @iad ||= IncomingAchDatum.find_by(id: meta['id'])
      end

      def process
        return unless iad.present?

        alert =
          Alert.create(
            user:,
            title:,
            subtitle: "#{iad.account.team.name} ACH transaction to #{iad.company_name} initiated on #{iad.external_created_at.strftime('%B %d, %Y')} was unsuccessful. We recommend retrying the payment once you have sufficient funds. If you believe this is in error, please contact your concierge.",
            meta: meta.merge(grouping: 'messages',
                             subject: "ACH transaction failed with #{iad.company_name}"),
            event: EVENT,
            team: iad.account.team
          )

        PushNotifications::Creator.new(
          user:,
          title:,
          body:
            "#{iad.account.team.name} ACH transaction to #{iad.company_name} initiated on #{iad.external_created_at.strftime('%B %d, %Y')} was unsuccessful.",
          event: EVENT,
          meta: meta.merge(grouping: 'messages',
                           subject: "ACH transaction failed with #{iad.company_name}"),
          priority: 'high'
        ).create

        IncomingAchDataMailer.failed(user:, iad:).deliver
      end

      def title
        'Your ACH transaction failed.'
      end

      def process_async
        process
      end
    end
  end
end
