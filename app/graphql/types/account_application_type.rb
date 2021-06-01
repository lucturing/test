module Types
  class AccountApplicationType < BaseObject
    description 'A application for a Zeta account'

    field :id, ID, null: true
    field :account_id, ID, null: true
    field :created_at, GraphQL::Types::ISO8601Date, null: true
    field :kyc_status, String, null: true
    def kyc_status
      @object.kyc_status&.to_json
    end
    field :status, String, null: true

    def status
      if @object.status.in?(
           [
             Vault::Interfaces::Treasury::Apply::REJECTED_STATUS,
             Vault::Interfaces::Treasury::Apply::APPROVED_STATUS,
             Vault::Interfaces::Treasury::Apply::MANUAL_REVIEW
           ]
         )
        @object.status
      else
        if Vault::Client.new(context: @object.bank_client).health_check_api
             .online?
          @object.status
        else
          Vault::Interfaces::Treasury::Apply::DELAYED_STATUS
        end
      end
    end

    field :tp_id, String, null: true
    field :users, [Types::UserType], null: true
  end
end
