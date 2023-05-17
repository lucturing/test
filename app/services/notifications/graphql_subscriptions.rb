module Notifications
  class GraphqlSubscriptions < Notifications::BaseSubscription
    subscribe to: Notifications::Event::COMMENT_CREATED do |payload|
    end

    subscribe to: Notifications::Event::COMMENT_UPDATED do |payload|
    end

    subscribe to: Notifications::Event::ACCOUNT_UPDATED do |payload|
    end

    subscribe to: Notifications::Event::GENERAL_BILL_UPDATE do |payload|
      account = Bill.find_by(id: payload.id)&.account
      if account
        PusherClient.new.trigger(
          channel: "private-accountUpdate-#{account.id}",
          message: 'general bill update'
        )
      end
    end

    subscribe to: Notifications::Event::BILL_PAYMENT_SAVED do |payload|
      if payload.affects_bill_reserve?
        PusherClient.new.trigger(
          channel: "private-accountUpdate-#{payload.account_id}",
          message: 'bill payment saved'
        )
      end
    end

    subscribe to:
                Notifications::Event::SUBACCOUNT_LEDGER_ITEM_SAVED do |payload|
      if payload.amount_changed?
        PusherClient.new.trigger(
          channel: "private-accountUpdate-#{payload.account_id}",
          message: 'ledger item saved'
        )
      end
    end

    subscribe to: Notifications::Event::CARD_UPDATED do |payload|
      PusherClient.new.trigger(
        channel: "private-accountUpdate-#{payload.account_id}",
        message: 'card updated'
      )
    end

    subscribe to: Notifications::Event::POSSIBLE_TRAN_MODIFIED do |payload|
      PusherClient.new.trigger(
        channel: "private-comingUp-#{payload.user_id}",
        message: 'possible tran modified'
      )
    end

    subscribe to: Notifications::Event::BILL_RESERVE_UPDATED do |payload|
    end

    subscribe to: Notifications::Event::FUNDING_OPTIONS_UPDATED do |payload|
      PusherClient.new.trigger(
        channel: "private-fundingOptions-#{payload.user_id}",
        message: 'funding options updated'
      )
    end

    subscribe to:
                Notifications::Event::FEATURE_ADOPTION_LEVEL_UPDATED do |payload|
      PusherClient.new.trigger(
        channel: "private-teamFeatures-#{payload.team_id}",
        message: 'feature level updated'
      )
    end
  end
end
