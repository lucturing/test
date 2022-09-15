module Notifications
  class Event
    # event names
    COMMENT_CREATED = 'comment.created'
    COMMENT_UPDATED = 'comment.updated'
    POSSIBLE_TRAN_MODIFIED = 'possible_tran.upserted'
    ACCOUNT_UPDATED = 'account.updated'
    BILL_PAYMENT_SAVED = 'bill_payment.saved'
    GENERAL_BILL_UPDATE = 'bill.updated'
    SUBACCOUNT_LEDGER_ITEM_SAVED = 'goal_ledger_item.saved'
    ACCOUNT_APPROVED = 'account.approved'
    FIRST_DEPOSIT_PROCESSED = 'account.first_ach_deposit_processed'
    FUNDING_OPTIONS_UPDATED = 'funding_options.updated'
    CARD_UPDATED = 'card.updated'
    FEATURE_ADOPTION_LEVEL_UPDATED = 'team.feature_adoption_level.updated'
    BILL_RESERVE_UPDATED = 'bill_reserve.updated'

    FRAUD_DATA_UPDATE = 'fraud.update'

    class << self
      def instrument(event_name, **payload)
        ActiveSupport::Notifications.instrument(event_name, payload)
      end

      def subscribe(event_name, &block)
        ActiveSupport::Notifications.subscribe(event_name) do |event|
          # can perform logging or any alerting/instrumentation here
          block.call(OpenStruct.new(**event.payload))
        end
      end

      def unsubscribe(event_name_or_subscriber)
        ActiveSupport::Notifications.unsubscribe event_name_or_subscriber
      end
    end
  end
end
