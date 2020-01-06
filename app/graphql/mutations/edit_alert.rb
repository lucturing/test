module Mutations
  class EditAlert < BaseMutation
    description "Creates an invitation for a user's partner"

    argument :id, ID, required: true
    argument :action, String, required: true

    field :alert, Types::AlertType, null: true
    field :errors, [Types::ErrorType], null: true

    ALLOWABLE_ACTIONS = %w(
      dismiss
      action
    )

    def resolve(id:, action:)
      return OpenStruct.new(
        alert: nil,
        errors: [error_response('user', 'must be signed in')]
      ) unless current_user

      alert = Alert.find_by(id: id)

      return OpenStruct.new(
        alert: nil,
        errors: [error_response('id', 'could not be found')]
      ) unless alert

      if action == 'dismiss'
        alert.dismiss!
      elsif action == 'action'
        alert.action!
      end

      OpenStruct.new(
        alert: alert,
        errors: []
      )
    end
  end
end