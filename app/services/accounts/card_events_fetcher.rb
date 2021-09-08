module Accounts
  class CardEventsFetcher
    attr_reader :account, :data

    def initialize(account:)
      @account = account
    end

    def fetch(from:, to: nil)
      if HiddenTemple::Client.online?
        HiddenTemple::CardEvents
          .new(id: account.tp_id)
          .retrieve(from: from, to: to)
      else
        account.vault_client.card_events_api.get(
          account_id: account.tp_id,
          from: from,
          to: to
        )
      end
    end
  end
end
