module Resolvers
  class LinkToken < BaseResolver
    type String, null: true

    def resolve
      return nil unless current_user

      client = PlaidApi::Base.new.client
      response =
        client.link_token.create(
          {
            user: { client_user_id: current_user.id.to_s },
            client_name: 'AskZeta',
            products: %w[auth],
            country_codes: %w[US CA],
            language: 'en',
            webhook: ENV.fetch('PLAID_CALLBACK_URL')
          }
        )
      LinkLog.create(
        data: response, source: 'Resolvers::LinkToken', user_id: current_user.id
      )

      response['link_token']
    end
  end
end
