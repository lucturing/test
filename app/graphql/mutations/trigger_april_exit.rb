module Mutations
  class TriggerAprilExit < BaseMutation
    description 'Called onExit from the april experience to update tax filings'

    field :ok, Boolean, null: true

    def resolve
      unless current_user
        return(
          OpenStruct.new(
            goal: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end
      AnalyticsEvent.create(user: current_user, name: 'trigger-april-exit')

      current_user.tax_filings.map do |filing|
        current_user.tax_filings.update_all(next_update_at: Time.current)
      end

      OpenStruct.new(ok: true)
    end
  end
end
