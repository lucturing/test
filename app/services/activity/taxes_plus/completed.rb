module Activity
  module TaxesPlus
    class Completed < Activity::Base
      include ApplicationHelper

      EVENT = 'taxes_plus_completed'

      def process
        title = '📠 Tax return success!'
        body =
          'Congrats! Your return has been accepted by the IRS. Tap for details.'

        PushNotifications::Creator.new(
          user: user,
          title: title,
          body: body,
          event: EVENT,
          meta: {
            id: meta['tax_filing_id'],
            grouping: 'taxes_plus'
          }
        ).create
      end

      def process_async
        process
      end
    end
  end
end
