module Activity
  module Bills
    class Stopped < Activity::Base
      include ApplicationHelper
      EVENT = 'bill_stopped'

      def bill
        @bill ||= Bill.find_by(id: meta['id'])
      end

      def process
        return unless bill.present?

        title = "#{bill.name} bill stopped"
        alert_body =
          "#{bill.deleter.first_name} stopped all future #{bill.name} bills."

        alert =
          Alert.create(
            user: user,
            title: title,
            subtitle: alert_body,
            event: EVENT,
            source: bill,
            meta: meta.merge(grouping: 'bills'),
            team: bill&.account&.team
          )
      end

      def process_async
        process
      end
    end
  end
end
