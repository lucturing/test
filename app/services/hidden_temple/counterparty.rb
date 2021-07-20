module HiddenTemple
  class Counterparty < Base
    RESOURCE = '/counterparties'
    attr_reader :counterparty

    def initialize(counterparty:)
      @counterparty = counterparty
    end

    def upsert
      if online?
        client.post(
          resource: RESOURCE,
          data: {
            external_id: counterparty.external_keys.last.token
          }
        )
      else
        true
      end
    end
  end
end
