module Counterparties
  class Relinker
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
        PlaidApi::TokenExchanger
          .new(keyset: counterparty.plaid_client)
          .exchange_public_token(public_token: params.public_token)
      counterparty.update(plaid_access_token: at, linked: true)

      unless counterparty.external_keys.present?
        Counterparties::PlaidCreator
          .new(params: {}, user: counterparty.creator)
          .update(
            existing: counterparty,
            data: {
              id: counterparty.plaid_account_id
            }
          )
      end
      counterparty.tap { |c| c.reload.update_funding_options }
    end
  end
end
