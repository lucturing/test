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

    def issue_for_person_to_account(person_id:, account_id:)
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
          idempotency_key: first_issue_idempotency_key(person_id: person_id)
        )
      if r.data&.id.present?
        user = User.find_by(tp_person_id: r.data.person_id)
        card =
          ::Card.create(
            user: user,
            account: account,
            last_four: r.data.last4,
            tp_id: r.data.id
          )
        ActivityEvent.create(
          user: user, event: 'account_card_on_its_way', meta: { id: account.id }
        )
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
