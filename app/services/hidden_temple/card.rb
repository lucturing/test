module HiddenTemple
  class Card < Base
    RESOURCE = '/cards'
    attr_reader :counterparty

    def initialize(card:)
      @card = card
    end

    def upsert
      if online?
        client.post(
          resource: RESOURCE,
          data: {
            account_id: card.account.tp_id,
            external_id: card.tp_id,
            mask: card.mask
          }
        )
      else
        true
      end
    end
  end
end
