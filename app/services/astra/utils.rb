module Astra
  class Utils
    ACTIVE_CARD_STATUS = 'approved'
    FLAGGED_CARD_STATUS = 'flagged'
    REJECTED_CARD_STATUS = 'rejected'

    class << self
      def tp_counterparty_id
        ENV['ASTRA_TP_COUNTERPARTY_ID']
      end

      def fbo_account_number
        Caching::SimpleValue
          .new('astra-fbo-account-number', expire_in: 3.months)
          .fetch_no_nil do
            Vault::Client
              .new
              .counterparty_api
              .get(id: tp_counterparty_id)
              .data
              .ach
              &.dig('account_number')
          end
      end

      def api_client
        ApiClient.astra
      end

      def institution_id
        'astra_ins_221'
      end

      def balance_webhook_name
        'balance_update'
      end

      def client_id
        ENV.fetch('ASTRA_CLIENT_ID')
      end

      def authorization_url(user:)
        user_intent_id = user.astra_user_intent_id
        phone_number = user.phone_number
        "#{ENV.fetch('ASTRA_OAUTH_URL')}?client_id=#{client_id}&redirect_uri=#{URI.encode_www_form_component(ENV.fetch('ASTRA_OAUTH_REDIRECT_URI'))}&response_type=code&user_intent_id=#{user_intent_id}&phone=#{phone_number}&phone_read_only=true"
      end

      def link_card_url(user:)
        user_intent_id = user.astra_user_intent_id
        phone_number = user.phone_number
        "#{ENV.fetch('ASTRA_LINK_CARD_URL')}?client_id=#{client_id}&redirect_uri=#{ENV.fetch('ASTRA_LINK_CARD_URL')}&user_intent_id=#{user_intent_id}&phone=#{phone_number}&debit_direct=true"
      end
    end
  end
end
