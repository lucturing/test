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
  end
end
