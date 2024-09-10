module Mutations
  module Admin
    class SendNotification < BaseMutation
      class MissingAppVersion < StandardError
      end
      graphql_name 'AdminSendNotification'

      description 'Send an "upgrade app" notification to a user or users'

      argument :target_app_version,
               Integer,
               required: false,
               description:
                 'Notify all user whose last app version is lower than this one'

      argument :user_id,
               ID,
               required: false,
               description: 'The user to trigger alert for'

      field :ok, Boolean, null: false
      field :errors, [Types::ErrorType], null: true

      def resolve(user_id: nil, target_app_version: nil)
        unless current_admin
          return(
            OpenStruct.new(
              ok: false,
              errors: [error_response('admin', 'must be signed in')]
            )
          )
        end

        if user_id.present?
          user = User.find(user_id)
          Users::UpgradeAppNotifJob.new.perform(user_id: user.id)
        else
          raise MissingAppVersion unless target_app_version.present?

          Users::UpgradeAppNotifJob.perform_later(target_app_version:)
        end

        OpenStruct.new(ok: true, errors: [])
      end
    end
  end
end
