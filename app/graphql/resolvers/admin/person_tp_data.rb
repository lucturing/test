module Resolvers
  module Admin
    class PersonTpData < BaseResolver
      argument :tp_person_id, String, required: true

      type Types::PersonTpDataType, null: true

      def resolve(tp_person_id:)
        ao = AccountOwnership.find_by(tp_owner_id: tp_person_id)
        client =
          Vault::Client.new(
            context: ao&.account&.bank_client || Vault::Client::TP_MISER_KEY
          )

        unless current_admin
          return(
            OpenStruct.new(
              id: nil, tp_online: client.online?, tp_data: {}.to_json
            )
          )
        end

        unless ao && ao.user
          return(
            OpenStruct.new(
              id: nil, tp_online: client.online?, tp_data: {}.to_json
            )
          )
        end

        AdminLog.create(
          action: 'Resolvers::Admin::PersonTpData',
          params: { id: ao.user.id },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser),
          conversation_id: context.dig(:log_params, :conversation_id)
        )

        if ao.user
          OpenStruct.new(
            id: ao.user.id,
            tp_online: client.online?,
            tp_data: client.person_api.get(id: tp_person_id).data&.to_json
          )
        else
          OpenStruct.new(
            id: nil, tp_online: client.online?, tp_data: {}.to_json
          )
        end
      end
    end
  end
end
