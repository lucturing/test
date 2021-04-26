module Mutations
  class EditAlert < BaseMutation
    description 'Edits an alert for the user'

    argument :id,
             ID,
             required: true,
             description: 'The comma-separated ID(s) of the Alert(s) to edit'
    argument :action, Types::Enum::AlertActionsType, required: true

    field :alert, Types::AlertType, null: true
    field :errors, [Types::ErrorType], null: true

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

      case action
      when 'dismiss'
        alerts.map(&:dismiss!)
      when 'action'
        alerts.map(&:action!)
      when 'delete'
        alerts.map(&:delete!)
      end

      OpenStruct.new(alert: alerts.first, errors: [])
    end
  end
end
