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
      client.post(
        resource: path,
        data: { person_id: person_id, account_id: account_id, type: 'debit' }
      )
    end

    # returns an array of objects
    def retrieve_from_person_id(person_id:)
      path = RESOURCE + "/#{person_id}" + RESOURCE_SUFFIX
      client.get(resource: path)
    end

    def create_from_response(response)
      d = OpenStruct.new(response)
      user = User.find_by(tp_id: d.person_id)
      account = Account.find_by(tp_id: d.account_id)
      unless user && account && account.user_ids.include?(user.id.to_s)
        return nil
      end
      if Card.find_by(user: user, account: account, last_four: d.last4)
        return nil
      end

      @card = Card.create(user: user, account: account, last_four: d.last4)
    end
  end
end
