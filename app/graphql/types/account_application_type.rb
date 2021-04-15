module Types
  class AccountApplicationType < BaseObject
    description 'A application for a Zeta account'

    field :id, ID, null: true
    field :status, String, null: true

    def status
      if @object.status.in?(
           [
             Treasury::Apply::REJECTED_STATUS,
             Treasury::Apply::APPROVED_STATUS,
             Treasury::Apply::MANUAL_REVIEW
           ]
         )
        @object.status
      else
        if Treasury::UptimeDetector.online?
          @object.status
        else
          Treasury::Apply::DELAYED_STATUS
        end
      end
    end

    field :tp_id, String, null: true
    field :created_at, String, null: true
    def created_at
      @object.created_at&.iso8601
    end

    field :kyc_status, String, null: true
    def kyc_status
      @object.kyc_status&.to_json
    end

    field :users, [Types::UserType], null: true

    field :account_id, ID, null: true
  end
end
