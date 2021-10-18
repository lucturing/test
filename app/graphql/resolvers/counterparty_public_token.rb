# ***** DEPRECATED *****
module Resolvers
  class CounterpartyPublicToken < BaseResolver
    argument :id, ID, required: true

    type String, null: true

    def resolve(id:)
      return nil unless current_user

      cp = current_user.counterparties.active.visible.find_by(id: id)
      return nil unless cp

      client = PlaidApi::Base.new.client
      args = {
        user: {
          client_user_id: current_user.id.to_s
        },
        client_name: 'AskZeta',
        products: %w[auth],
        country_codes: %w[US],
        language: 'en',
        webhook: ENV.fetch('PLAID_CALLBACK_URL')
      }

      if cp
        args[:access_token] = cp.plaid_access_token
        args[:products] = []
      end

      response =
        begin
          client.link_token.create(args)
        rescue Plaid::InvalidInputError => e
          { error_code: e.error_code, message: e.message, link_token: nil }
        end
      LinkLog.create(
        data: response,
        source: 'Resolvers::CounterpartyPublicToken',
        user_id: current_user.id
      )

      response['link_token']
    end
  end
end
