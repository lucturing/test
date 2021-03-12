module Mutations
  class DismissNotification < BaseMutation
    description 'Dismisses all alerts related to a given PushRollup\'s events'

    field :ok, Boolean, null: true
    field :errors, [Types::ErrorType], null: true

    argument :id, ID, required: true

    def resolve(id:)
      unless current_user
        return(
          OpenStruct.new(
            ok: false, errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      dismisser = PushNotifications::RollupDismisser.new(rollup_id: id)

      if dismisser.dismiss
        OpenStruct.new(ok: true, errors: [])
      else
        OpenStruct.new(
          ok: false,
          errors: [error_response('push_rollup', dismisser.errors.join(', '))]
        )
      end
    end
  end
end
