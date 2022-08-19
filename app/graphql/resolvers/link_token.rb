module Resolvers
  class LinkToken < BaseResolver
    type String, null: true

    argument :counterparty_id, ID, required: false
    argument :obj_id, ID, required: false
    argument :obj_type, String, required: false
    argument :oauth_redirect_uri, String, required: false
    argument :platform, String, required: false

    def resolve(
      counterparty_id: nil,
      obj_id: nil,
      obj_type: 'Counterparty',
      oauth_redirect_uri: nil,
      platform: nil
    )
      return nil unless current_user && obj_type

      # works for Liabilities and counterparties
      client = ::Counterparty.default_plaid_client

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

      if platform == 'android'
        args[:android_package_name] =
          if ENV['SERVER_ENV'] == 'production'
            'com.askzeta.aZetaFi'
          else
            'com.askzeta.zetafipreprod'
          end
      elsif oauth_redirect_uri
        args[:redirect_uri] = oauth_redirect_uri
      end

      if obj_type == 'Counterparty'
        cp = current_user.counterparties.find_by(id: obj_id || counterparty_id)
        if cp
          if cp.plaid_client == 'lcb'
            return(
              { error_code: e.error_code, message: e.message, link_token: nil }
            )
          end
          args[:access_token] = cp.plaid_access_token
          args[:products] = []
          client = PlaidApi::Base.new(keyset: cp.plaid_client).client
        end
      elsif obj_type == 'ExternalAccount'
        acc =
          ::ExternalAccount
            .where(creator: [current_user, current_user&.partner].compact)
            .find_by(id: obj_id)
        if acc
          return nil unless acc.plaid_access_token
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

      response =
        begin
          client.link_token.create(args)
        rescue Plaid::InvalidInputError,
               Plaid::ItemError,
               Plaid::InvalidRequestError => e
          ErrorLog.create(
            location: "#{self.class}#resolve",
            message: 'Link Token Creation issue',
            data: {
              obj_id: obj_id,
              obj_type: obj_type,
              oauth_redirect_uri: oauth_redirect_uri,
              platform: platform,
              plaid_args: args,
              error: e.inspect
            }
          )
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
