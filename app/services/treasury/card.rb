module Treasury
  class Card < Base
    RESOURCE = '/person'
    RESOURCE_SUFFIX = '/card'

    attr_reader :card

    def initialize(card:)
      @card = card
    end

    def root_resource
      RESOURCE + "/#{user.id}" + RESOURCE_SUFFIX
    end

    # returns a single object
    def retrieve
      return nil unless card
      client.get(resource: root_resource + "/#{card.id}")
    end

    # returns an array of objects
    def retrieve_from_user(user:)
      client.get(resource: root_resource)
    end

    def create_all_for_user(user:)
      card_data = retrieve_from_user(user: user)
      card_data.map { |response| create_from_response(response) }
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
