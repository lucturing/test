module Resolvers
  module Admin
    class AccountTpData < BaseResolver
      argument :tp_id, String, required: true

      type Types::AccountTpDataType, null: true

      def resolve(tp_id:)
        unless current_admin
          return(
            OpenStruct.new(
              id: nil,
              tp_online:
                Vault::Client
                  .new(context: Vault::Client::TP_MISER_KEY)
                  .health_check_api
                  .online?,
              tp_data: {}.to_json
            )
          )
        end

        account = ::Account.find_by(tp_id: tp_id)
        client =
          Vault::Client.new(
            context: account&.bank_client || Vault::Client::TP_MISER_KEY
          )

        AdminLog.create(
          action: 'Resolvers::Admin::AccountTpData',
          params: {
            id: account.id
          },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser),
          conversation_id: context.dig(:log_params, :conversation_id)
        )
        if account
          OpenStruct.new(
            id: account.id,
            tp_online: client.health_check_api.online?,
            tp_data: client.account_api.get(id: account.tp_id).data.to_json
          )
        else
          OpenStruct.new(
            id: nil,
            tp_online: client.health_check_api.online?,
            tp_data: {}.to_json
          )
        end
      end
    end
  end
end
