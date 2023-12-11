module Activity
  module Users
    class TaxDocAvailable < Activity::Base
      EVENT = 'tax_doc_available'

      def process
        AccountMailer.tax_1099(user: user).deliver
        PushNotifications::Creator.new(
          user: user,
          title: 'Your 1099-INT form is now available',
          body: 'Tap to view.',
          event: EVENT,
          meta: {
            grouping: 'tax_statements'
          }
        ).create
      end

      def process_async
        process
      end
    end
  end
end
