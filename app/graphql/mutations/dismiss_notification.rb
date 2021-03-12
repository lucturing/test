module Mutations
  class DismissNotification < BaseMutation
    description 'Dismisses all alerts related to a given PushEvent'

    field :errors, [Types::ErrorType], null: true

    argument :id, ID, required: true

    def resolve(id:)
      unless current_user
        return(
          OpenStruct.new(
            conversation: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )

        dismisser =
          PushNotifications::RollupDismisser.new(
            user: current_user, rollup_id: id
          )

        if dismisser.dismiss
          OpenStruct.new(ok: true, errors: [])
        else
          OpenStruct.new(ok: false, errors: [error_response(dismisser.errors)])
        end
      end
    end
  end
end
