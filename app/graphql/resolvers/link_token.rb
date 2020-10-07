module Resolvers
  class LinkToken < BaseResolver
    type String, null: true

    argument :counterparty_id, ID, required: false

    def resolve(counterparty_id: nil)
      return nil unless current_user

      client = PlaidApi::Base.new.client
      args = {
        user: { client_user_id: current_user.id.to_s },
        client_name: 'AskZeta',
        products: %w[auth],
        country_codes: %w[US CA],
        language: 'en',
        webhook: ENV.fetch('PLAID_CALLBACK_URL')
      }

      if counterparty_id
        cp = Counterparty.find_by(id: counterparty_id)
        if cp
          args[:access_token] = cp.plaid_access_token
          args[:products] = []
        end
      end

      response =
        begin
          client.link_token.create(args)
        rescue Plaid::InvalidInputError => e
          { error_code: e.error_code, message: e.message, link_token: nil }
        end
      LinkLog.create(
        data: response, source: 'Resolvers::LinkToken', user_id: current_user.id
      )

      response['link_token']
    end
  end
end
