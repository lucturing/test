module Notifications
  class GraphqlSubscriptions < Notifications::BaseSubscription
    subscribe to: Notifications::Event::COMMENT_CREATED do |payload|
      # Note: this does not push out an update to a single conversation, but to all user conversations.
      WasabiSchema.subscriptions.trigger(
        'conversations',
        {},
        nil,
        scope: payload.user_id
      )
    end

    subscribe to: Notifications::Event::ACCOUNT_UPDATED do |payload|
      trigger_accounts_update payload.user_id if payload.balance_changed?
    end

    subscribe to: Notifications::Event::BILL_PAYMENT_SAVED do |payload|
      trigger_accounts_update payload.user_id if payload.affects_bill_reserve?
    end

    subscribe to: Notifications::Event::GOAL_LEDGER_ITEM_SAVED do |payload|
      trigger_accounts_update payload.user_id if payload.amount_changed?
    end

    subscribe to: Notifications::Event::CARD_UPDATED do |payload|
      trigger_accounts_update payload.user_id
    end

    subscribe to: Notifications::Event::POSSIBLE_TRAN_MODIFIED do |payload|
      WasabiSchema.subscriptions.trigger(
        'overviewComingUp',
        { limit: Resolvers::OverviewComingUp::OVERVIEW_UI_DEFAULT_LIMIT },
        nil,
        scope: payload[:user_id]
      )
    end

    def self.trigger_accounts_update(user_id)
      WasabiSchema.subscriptions.trigger('accounts', {}, nil, scope: user_id)
    end
  end
end
