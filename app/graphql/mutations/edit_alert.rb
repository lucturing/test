module Mutations
  class EditAlert < BaseMutation
    description 'Edits an alert for the user'

    argument :id, ID, required: true
    argument :action, String, required: true

    field :alert, Types::AlertType, null: true
    field :errors, [Types::ErrorType], null: true

    ALLOWABLE_ACTIONS = %w[dismiss action]

    def resolve(id:, action:)
      unless current_user
        return(
          OpenStruct.new(
            alert: nil, errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      alerts = Alert.where(id: id.to_s.split(','))

      unless alerts.present?
        return(
          OpenStruct.new(
            alert: nil, errors: [error_response('id', 'could not be found')]
          )
        )
      end

      if action == 'dismiss'
        alerts.map(&:dismiss!)
      elsif action == 'action'
        alerts.map(&:action!)
      end

      OpenStruct.new(alert: alerts.first, errors: [])
    end
  end
end
