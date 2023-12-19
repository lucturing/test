module Activity
  module TaxesPlus
    class Rejected < Activity::Base
      include ApplicationHelper

      EVENT = 'taxes_plus_rejected'

      def process
        title = '🪓 Tax return rejected'
        body =
          'Your return has been rejected by the IRS and needs your attention. Tap for details.'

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
