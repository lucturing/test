module CardEvents
  class ProcessorJob < ActiveJob::Base
    queue_as :low

    def perform(card_event_id:, account_id:)
      card_event = CardEvent.find_by(id: card_event_id)
      account = Account.find_by(id: account_id)

      if account.present? && card_event.present?
        unless card_event.denied?
          CardEvents::Processor
            .new(account: account, card_event: card_event)
            .process(retry_async: false)
        end
      else
        raise SafeJobRetryError.new
      end
    end
  end
end
