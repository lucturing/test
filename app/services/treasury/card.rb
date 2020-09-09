module Treasury
  class Card < Base
    RESOURCE = '/person'
    RESOURCE_SUFFIX = '/card'

    attr_reader :card

    def initialize(card: nil)
      @card = card
    end

    # returns a single object
    def retrieve
      return nil unless card
      path = RESOURCE + "/#{card.user.tp_id}" + RESOURCE_SUFFIX + "/#{card.id}"
      client.get(resource: path)
    end

    def issue_for_person_to_account(person_id:, account_id:)
      path = RESOURCE + "/#{person_id}" + RESOURCE_SUFFIX
      r =
        client.post(
          resource: path, data: { account_id: account_id, type: 'debit' }
        )
      ::Card.create(
        user: User.find_by(tp_person_id: r.data.person_id),
        account: ::Account.find_by(tp_id: r.data.account_id),
        last_four: r.data.last4,
        tp_id: r.data.id
      )
    end

    # returns an array of objects
    def retrieve_from_person_id(person_id:)
      path = RESOURCE + "/#{person_id}" + RESOURCE_SUFFIX
      client.get(resource: path)
    end
  end
end
