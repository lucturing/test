module Canary
  module Monitors
    module CardEvents
      class TranMatchupChecker
        THRESHOLD = 5
        attr_reader :from
        def process(from: nil)
          @from = from || 7.days.ago
          return if missing_tran_ids.blank?

          ErrorLog.create(
            message:
              "Detected #{missing_tran_ids.count} eligible CardEvent(s) missing a transaction ID",
            data: {
              ids: missing_tran_ids.pluck(:id)
            },
            location: self.class.name
          )
        end

        def missing_tran_ids
          CardEvent
            .where(
              'created_at BETWEEN ? AND ?',
              from.beginning_of_day,
              THRESHOLD.hours.ago
            )
            .where.not(message_type: CardEvent::NON_TRANSACTION_EVENTS)
            .where.not(status: 'denied')
            .where(tran_id: nil)
        end
      end
    end
  end
end
