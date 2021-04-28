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

    def first_issue_idempotency_key(person_id:)
      unless person_id.present?
        raise MissingRequiredFieldError.new(
                'person_id must be a non-empty string'
              )
      end
      @idempotency_key ||= Base64.encode64("#{person_id}-first-issue")
    end

    def sync_cards(person_id:)
      r = client.get(resource: "/person/#{person_id}/card")
      card_data = r.to_h.dig(:data, :data) || []
      card_data.map do |card_info|
        create_card_from_data(data: OpenStruct.new(card_info))
      end
    end

    def create_card_from_data(data:)
      unless data.id
        raise ::Treasury::Errors::CardIssueError.new(
                "Card could not be created #{data.to_h.to_json}"
              )
      end
      existing = ::Card.find_by(tp_id: data.id)
      return existing if existing
      user = User.find_by(tp_person_id: data.person_id)
      account = ::Account.find_by(tp_id: data.account_id)
      unless account
        raise ::Treasury::Errors::CardIssueError.new(
                "Card could not be created #{data.to_h.to_json}"
              )
      end
      card =
        ::Card.create(
          user: user, account: account, last_four: data.last4, tp_id: data.id
        )
      ActivityEvent.create(
        user: user, event: 'account_card_on_its_way', meta: { id: account.id }
      )
    end

    def issue_for_person_to_account(person_id:, account_id:, idempotency_key:)
      unless person_id.present?
        raise MissingRequiredFieldError.new(
                'person_id must be a non-empty string'
              )
      end

      unless account_id.present?
        raise MissingRequiredFieldError.new(
                'account_id must be a non-empty string'
              )
      end

      path = RESOURCE + "/#{person_id}" + RESOURCE_SUFFIX
      account = ::Account.find_by(tp_id: account_id)
      r =
        client.post(
          resource: path,
          data: { account_id: account_id, type: 'debit' },
          idempotency_key: idempotency_key
        )

      if r.data&.id.present?
        create_card_from_data(data: r.data)
      elsif r.status == 202 # issued, but idempotent
        sync_cards(person_id: person_id)
      else
        raise ::Treasury::Errors::CardIssueError.new(
                "Card could not be issued for tp_person_id #{person_id}"
              )
      end
    end

    # returns an array of objects
    def retrieve_from_person_id(person_id:)
      path = RESOURCE + "/#{person_id}" + RESOURCE_SUFFIX
      client.get(resource: path)
    end
  end
end
