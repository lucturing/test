module ExternalAccounts
  class Relinker
    attr_reader :params, :user, :obj

    def initialize(params:, user:)
      @params = OpenStruct.new(params)
      @user = user
      @obj = find_external_account
      raise Exception, 'User must be present' unless user.present?

      return if @obj.present?

      raise Exception,
            "ExternalAccount with id #{@params.obj_id} could not be found"
    end

    def find_external_account
      ExternalAccount.find_by(
        id: params.obj_id,
        creator_id: user.me_and_partners.map(&:id)
      )
    end

    def accounts_to_update
      @accounts_to_update ||= obj.this_with_siblings.to_a
    end

    def process
      WebhookRecord.create(source: 'plaid', params:)
      at =
        PlaidApi::TokenExchanger
        .new(keyset: 'zeta')
        .exchange_public_token(public_token: params.public_token)
      accounts_to_update.map do |o|
        o.update(plaid_access_token: at, linked: true)
        ExternalAccounts::UpdateJob.perform_later(external_account_id: o.id)
      end

      obj.reload
    end
  end
end
