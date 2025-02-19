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
        user = User.find_by(id: user_id)

        if user_id.present? && user.blank?
          return OpenStruct.new(
            ok: false,
            errors: [
              error_response('user', 'could not be found')
            ]
          )
        elsif user.present?
          Users::UpgradeAppNotifJob.new.perform(user_id: user.id)
        else
          if target_app_version.blank?
            return OpenStruct.new(
              ok: false,
              errors: [
                error_response(
                  'targetAppVersion',
                  'must be specified when userId is blank'
                )
              ]
            )
          end

          Users::UpgradeAppNotifJob.perform_later(target_app_version:)
        end

        OpenStruct.new(ok: true, errors: [])
      end
    end
  end
end
