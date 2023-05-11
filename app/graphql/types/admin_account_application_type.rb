module Types
  class AdminAccountApplicationType < BaseObject
    description 'A application for a Zeta account'

    field :id, ID, null: true
    field :account_id, ID, null: true
    field :account_type, String, null: true
    field :bank_client, String, null: true
    field :created_at, GraphQL::Types::ISO8601DateTime, null: true
    field :updated_at, GraphQL::Types::ISO8601DateTime, null: true
    field :submitted_at, GraphQL::Types::ISO8601DateTime, null: true
    field :final_decisioned_at, GraphQL::Types::ISO8601DateTime, null: true
    field :manual_review_mailers_sent_at,
          GraphQL::Types::ISO8601DateTime,
          null: true
    field :kyc_status, String, null: true
    def kyc_status
      @object&.kyc_status&.to_json
    end
    field :kyc_model, String, null: true
    field :status, String, null: true

    def status
      if @object.status.in?(
           [
             Treasury::Utils::REJECTED_STATUS,
             Treasury::Utils::APPROVED_STATUS,
             Treasury::Utils::MANUAL_REVIEW
           ]
         )
        @object.status
      else
        if Vault::Client
             .new(context: @object.bank_client)
             .health_check_api
             .online?
          @object.status
        else
          Treasury::Utils::DELAYED_STATUS
        end
      end
    end

    field :tp_id, String, null: true
    field :users, [Types::AdminUserType], null: true
    field :person_application_ids, [ID], null: true
  end
end
