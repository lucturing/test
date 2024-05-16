module Types
  class AccountApplicationType < BaseObject
    description 'A application for a Zeta account'

    field :id, ID, null: true
    field :account_id, ID, null: true
    field :account_type, String, null: true
    field :bank_client, String, null: true
    field :created_at, GraphQL::Types::ISO8601Date, null: true
    field :kyc_status,
          String,
          null: true,
          description: '[DEPRECATED] - use status field instead'
    def kyc_status
      @object&.kyc_status&.to_json
    end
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

    field :manual_review_mailers_sent_at,
          GraphQL::Types::ISO8601DateTime,
          null: true
    field :tp_id, String, null: true
    field :person_applications, [Types::PersonApplicationType], null: true
  end
end
