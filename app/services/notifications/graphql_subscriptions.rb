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

    subscribe to: Notifications::Event::COMMENT_UPDATED do |payload|
      # Note: this does not push out an update to a single conversation, but to all user conversations.
      WasabiSchema.subscriptions.trigger(
        'conversations',
        {},
        nil,
        scope: payload.user_id
      )
    end

    subscribe to: Notifications::Event::ACCOUNT_UPDATED do |payload|
      if payload.balance_changed? || payload.card_updated?
        trigger_accounts_update(payload.user_id, payload.id)
      end
    end

    subscribe to: Notifications::Event::GENERAL_BILL_UPDATE do |payload|
      account = Bill.find_by(id: payload.id)&.account
      if account
        PusherClient.new.client.trigger(
          "private-accountUpdate-#{account.id}",
          'general bill update',
          {}
        )
        account.users.map do |user|
          trigger_accounts_update(user.id, account.id)
        end
      end
    end

    subscribe to: Notifications::Event::BILL_PAYMENT_SAVED do |payload|
      if payload.affects_bill_reserve?
        PusherClient.new.client.trigger(
          "private-accountUpdate-#{payload.account_id}",
          'bill payment saved',
          {}
        )
        trigger_accounts_update(payload.user_id, payload.account_id)
      end
    end

    subscribe to:
                Notifications::Event::SUBACCOUNT_LEDGER_ITEM_SAVED do |payload|
      if payload.amount_changed?
        PusherClient.new.client.trigger(
          "private-accountUpdate-#{payload.account_id}",
          'ledger item saved',
          {}
        )
        trigger_accounts_update(payload.user_id, payload.account_id)
      end
    end

    subscribe to: Notifications::Event::CARD_UPDATED do |payload|
      PusherClient.new.client.trigger(
        "private-accountUpdate-#{payload.account_id}",
        'card updated',
        {}
      )
      trigger_accounts_update payload.user_id, payload.account_id
    end

    subscribe to: Notifications::Event::POSSIBLE_TRAN_MODIFIED do |payload|
      PusherClient.new.client.trigger(
        "private-comingUp-#{payload.user_id}",
        'possible tran modified',
        {}
      )

      WasabiSchema.subscriptions.trigger(
        'overviewComingUp',
        {
          limit: Resolvers::OverviewComingUp::OVERVIEW_UI_DEFAULT_LIMIT,
          account_id: payload.account_id
        },
        nil,
        scope: payload.user_id
      )
    end

    subscribe to: Notifications::Event::BILL_RESERVE_UPDATED do |payload|
      account = Account.find_by(id: payload.account_id)
      next if account.blank?

      account.users.each do |user|
        WasabiSchema.subscriptions.trigger(
          'overviewComingUp',
          {
            limit: Resolvers::OverviewComingUp::OVERVIEW_UI_DEFAULT_LIMIT,
            account_id: payload.account_id
          },
          nil,
          scope: user.id
        )
      end
    end

    subscribe to: Notifications::Event::FUNDING_OPTIONS_UPDATED do |payload|
      PusherClient.new.client.trigger(
        "private-fundingOptions-#{payload.user_id}",
        'funding options updated',
        {}
      )
      if payload.async?
        ::Graphql::SubscriptionUpdaterJob.perform_later(
          subscription_name: 'fundingOptions',
          args: {
            account_id: payload.account_id
          },
          scope: payload.user_id
        )
      else
        WasabiSchema.subscriptions.trigger(
          'fundingOptions',
          { account_id: payload.account_id },
          nil,
          scope: payload[:user_id]
        )
      end
    end

    subscribe to:
                Notifications::Event::FEATURE_ADOPTION_LEVEL_UPDATED do |payload|
      PusherClient.new.client.trigger(
        "private-teamFeatures-#{payload.team_id}",
        'feature level updated',
        {}
      )
      WasabiSchema.subscriptions.trigger(
        'teamFeatureAdoptionLevel',
        { id: payload.team_id },
        nil,
        scope: payload[:user_id]
      )
    end

    def self.trigger_accounts_update(user_id, account_id = nil)
      WasabiSchema.subscriptions.trigger('accounts', {}, nil, scope: user_id)
      if account_id.present?
        WasabiSchema.subscriptions.trigger(
          'account',
          { account_id: account_id },
          nil,
          scope: user_id
        )
      end
    end
  end
end
