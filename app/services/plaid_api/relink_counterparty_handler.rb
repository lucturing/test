module PlaidApi
  class RelinkCounterpartyHandler < Base
    attr_reader :params, :user, :counterparty

    alias obj counterparty

    def initialize(params:, user:)
      @params = OpenStruct.new(params)
      @user = user
      @counterparty = find_counterparty
      raise Exception.new('User must be present') unless user.present?
      unless counterparty.present?
        raise Exception.new(
                "Counterparty with id #{findable_id} could not be found"
              )
      end
    end

    def findable_id
      params.obj_id || params.counterparty_id || params.objId
    end

    def find_counterparty
      user.counterparties.find_by(id: findable_id)
    end

    def process
      wr = WebhookRecord.create(source: 'plaid', params: params)
      at =
        TokenExchanger.new.exchange_public_token(
          public_token: params.public_token
        )
      counterparty.update(plaid_access_token: at, linked: true)

      unless counterparty.external_keys.present?
        PlaidApi::LinkCounterpartyHandler
          .new(params: {}, user: counterparty.creator)
          .update(
            existing: counterparty,
            data: {
              id: counterparty.plaid_account_id
            }
          )
      end
      counterparty
    end
  end
end
