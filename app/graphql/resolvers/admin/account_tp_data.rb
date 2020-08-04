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
              tp_online: Treasury::UptimeDetector.online?,
              tp_data: {}.to_json
            )
          )
        end

        account = Account.find_by(tp_id: tp_id)
        if account
          OpenStruct.new(
            id: account.id,
            tp_online: Treasury::UptimeDetector.online?,
            tp_data: Treasury::Account.new(account: account).retrieve.to_json
          )
        else
          OpenStruct.new(
            id: nil,
            tp_online: Treasury::UptimeDetector.online?,
            tp_data: {}.to_json
          )
        end
      end
    end
  end
end
