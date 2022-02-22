module CardEvents
  class ProcessorJob < ActiveJob::Base
    queue_as :low

    def perform(card_event_id:, account_id:)
      card_event = CardEvent.find_by(id: card_event_id)
      account = Account.find_by(id: account_id)

      if account.present? && card_event.present? && !card_event.denied?
        processor =
          CardEvents::Processor.new(account: account, card_events: [card_event])
        processor.process(retry_async: false)

        if card_event.reload.tran.blank?
          ErrorLog.create(
            location: "#{self.class}#perform",
            message:
              "CardEvent #{card_event.id} (#{card_event.message_type}) could not be matched to a transaction",
            data: {
              card_event_id: card_event.id,
              message_type: card_event.message_type
            },
            source: card_event
          )
        end
      else
        raise SafeJobRetryError.new
      end
    end
  end
end
