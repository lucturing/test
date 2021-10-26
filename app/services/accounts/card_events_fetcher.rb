module Accounts
  class CardEventsFetcher
    attr_reader :account, :data

    def initialize(account:)
      @account = account
    end

    def fetch(from:, to: nil)
      data = []
      account.cards.map do |card|
        if HiddenTemple::Client.online?
          data <<
            HiddenTemple::CardEvent
              .new(card_id: card.tp_id)
              .retrieve(from: from, to: to)
        else
          data <<
            account.vault_client.card_event_api.get(
              card_id: card.tp_id,
              from: from,
              to: to
            )
        end
      end
      data.flatten
    end
  end
end
