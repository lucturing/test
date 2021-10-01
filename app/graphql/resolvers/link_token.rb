module Resolvers
  class LinkToken < BaseResolver
    type String, null: true

    argument :counterparty_id, ID, required: false
    argument :obj_id, ID, required: false
    argument :obj_type, String, required: false
    argument :oauth_redirect_uri, String, required: false

    def resolve(
      counterparty_id: nil,
      obj_id: nil,
      obj_type: 'Counterparty',
      isMobile: false,
      oauth_redirect_uri: nil
    )
      return nil unless current_user

      client =
        if obj_type == 'ExternalAccount'
          PlaidApi::Base.new(keyset: 'zeta').client # Zeta keys
        else
          ::Counterparty.default_plaid_client
        end

      args = {
        user: {
          client_user_id: current_user.id.to_s
        },
        client_name: 'AskZeta',
        products: %w[auth transactions],
        country_codes: %w[US],
        language: 'en',
        webhook: ENV.fetch('PLAID_CALLBACK_URL')
      }

      args[:redirect_uri] = oauth_redirect_uri if oauth_redirect_uri

      if obj_type
        # new flow
        if obj_type == 'Counterparty'
          cp =
            current_user.counterparties.find_by(id: obj_id || counterparty_id)
          if cp
            args[:access_token] = cp.plaid_access_token
            args[:products] = []
            client = PlaidApi::Base.new(keyset: cp.plaid_client).client
          end
        elsif obj_type == 'ExternalAccount'
          acc = current_user.all_external_accounts.find_by(id: obj_id)
          if acc
            args[:access_token] = acc.plaid_access_token
            args[:products] = []
          else
            args[:products] = %w[liabilities]
            filters = { credit: { account_subtypes: ['credit card'] } }

            if current_user.features.include?('extended_liablities')
              filters[:loan] = { account_subtypes: %w[mortgage student] }
            end

            args[:account_filters] = filters
          end
        end
      else
        # old flow - assume a counterparty
        if counterparty_id
          cp = ::Counterparty.find_by(id: counterparty_id)
          if cp
            args[:access_token] = cp.plaid_access_token
            args[:products] = []
          end
        end
      end

      response =
        begin
          client.link_token.create(args)
        rescue Plaid::InvalidInputError => e
          { error_code: e.error_code, message: e.message, link_token: nil }
        end
      LinkLog.create(
        data: response,
        source: 'Resolvers::LinkToken',
        user_id: current_user.id
      )

      response['link_token']
    end
  end
end
