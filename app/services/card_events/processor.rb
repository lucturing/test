module CardEvents
  class Processor
    attr_reader :account, :card_event

    delegate :trace_id,
             :trace,
             :id,
             :denied?,
             :owner_notified_at,
             :notifiable?,
             to: :card_event
    delegate :merchant_location, to: :trace, allow_nil: true

    def initialize(account:, card_event:)
      @account = account
      @card_event = card_event
    end

    def process(retry_async: true)
      if denied? && notifiable? && owner_notified_at.nil?
        if card_event.card.companion?
          card_event.card.account.users
        else
          [card_event.card.user]
        end.map do |user|
          ActivityEvent.create(
            user: user,
            event: Activity::CardEvents::Decline::EVENT,
            meta: {
              id: card_event.id
            }
          )
        end

        card_event.update(owner_notified_at: Time.current)
        return false
      end

      if card_event.message_type == CardEvent::TOKEN_ACTIVATION_REQUEST
        Cards::SyncDigitalWalletTokensJob
          .set(wait: 15.seconds)
          .perform_later(card_id: card_event.card.id)
      end

      return false unless eligible?

      update
      terminate_single_use_card
      return unless retry_async
      return if matched_tx || denied?

      # if theres no tx after 3 days, dont keep retrying
      return if card_event.created_at < 72.hours.ago
      CardEvents::ProcessorJob
        .set(wait: 10.minutes)
        .perform_later(account_id: account.id, card_event_id: id)
    end

    private

    def eligible?
      !card_event.message_type.in?(CardEvent::NON_TRANSACTION_EVENTS)
    end

    def terminate_single_use_card
      return unless card_event.card&.terminate_after_first_use?

      Cards::Terminator.new(card: card_event.card, reason: Card::SINGLE_USE)
        .process
    end

    def update
      return false unless matched_tx
      card_event.update!(tran: matched_tx)
      if matched_tx.merchant_location.blank?
        matched_tx.update(merchant_location: merchant_location)
      end
    end

    def matched_tx
      @matched_tx ||= account.trans.find_by(external_trace_id: trace_id)
    end
  end
end
