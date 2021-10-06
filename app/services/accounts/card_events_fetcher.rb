module Accounts
  class CardEventsFetcher
    attr_reader :account, :data

    def initialize(account:)
      @account = account
    end

    def fetch(from:, to: nil)
      if HiddenTemple::Client.online?
        HiddenTemple::CardEvent
          .new(id: account.tp_id)
          .retrieve(from: from, to: to)
      else
        data = []
        account.cards.map do |card|
          data <<
            account.vault_client.card_event_api.get(
              card_id: card.tp_id,
              from: from,
              to: to
            )
        end
        data.flatten
      end
    end
  end
end
