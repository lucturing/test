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

    field :decline_reason, String, null: true
    def decline_reason
      @object.decline_reason
    end

    field :account_id, ID, null: true
  end
end
