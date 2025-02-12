module Resolvers
  class LinkToken < BaseResolver
    type String, null: true

    argument :counterparty_id, ID, required: false
    argument :obj_id, ID, required: false
    argument :obj_type, String, required: false
    argument :oauth_redirect_uri, String, required: false
    argument :platform, String, required: false
    argument :enable_multi_item_link, Boolean, required: false

    def resolve(
      counterparty_id: nil,
      obj_id: nil,
      obj_type: 'Counterparty',
      oauth_redirect_uri: nil,
      platform: nil,
      enable_multi_item_link: false
    )
      return nil unless current_user && obj_type

      # works for Liabilities and counterparties
      client = ::Counterparty.default_plaid_client

      args = {
        user: {
          client_user_id: current_user.id.to_s
        },
        client_name: 'Zeta',
        products: %w[auth],
        country_codes: %w[US],
        language: 'en',
        webhook: ENV.fetch('PLAID_CALLBACK_URL'),
        enable_multi_item_link:
      }
      if enable_multi_item_link
        args[:update] = { account_selection_enabled: true }
      end

      if enable_multi_item_link && !current_user.plaid_user_token
        request = Plaid::UserCreateRequest.new(
          {
            client_user_id: current_user.id.to_s
          }
        )

        response = client.user_create(request)
        current_user.update(plaid_user_token: response.user_token,
                            plaid_user_id: response.user_id)
      end

      if current_user.plaid_user_token
        args[:user_token] = current_user.plaid_user_token
      end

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
          return nil if cp.plaid_client == 'lcb'
          return nil if cp.plaid_access_token.nil?

          args[:access_token] = cp.plaid_access_token
          args[:products] = []
          client = PlaidApi::Base.new(keyset: cp.plaid_client).client
        end
      elsif obj_type == 'ExternalAccount'
        acc =
          ::ExternalAccount
          .where(creator_id: current_user.me_and_partners.map(&:id))
          .find_by(id: obj_id)
        if acc
          return nil unless acc.plaid_access_token

          args[:access_token] = acc.plaid_access_token
          args[:products] = []
        else
          args[:products] = %w[liabilities]
          filters = { credit: { account_subtypes: ['credit card'] } }

          args[:account_filters] = filters
        end
      end

      SystemLog.create(
        data: args,
        event: 'link_token_init',
        message: 'Link token was initialized',
        source: current_user
      )

      response =
        begin
          client.link_token_create(args)
        rescue Plaid::ApiError => error
          e = PlaidApi::ApiError.new(error: e)
          return OpenStruct.new if e.item_removed?

          ErrorLog.create(
            location: 'Resolvers::LinkToken',
            message: 'link token failed to create',
            data: {
              error:,
              args:,
              obj_id:,
              obj_type:
            }
          )
          raise error
        end
      LinkLog.create(
        data: response,
        source: 'Resolvers::LinkToken',
        user_id: current_user.id
      )

      response.link_token
    end
  end
end
