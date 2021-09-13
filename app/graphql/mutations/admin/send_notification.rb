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

        users =
          begin
            if user_id.present?
              [User.find(user_id)]
            else
              if target_app_version.present?
                User.where('last_app_version < ?', target_app_version)
              else
                raise MissingAppVersion
              end
            end
          end

        ActivityEvent.create!(
          users.map do |user|
            { user: user, event: Activity::Users::UpgradeApp::EVENT }
          end
        )

        OpenStruct.new(ok: true, errors: [])
      rescue ActiveRecord::RecordNotFound
        OpenStruct.new(
          ok: false,
          errors: [error_response('user', 'could not be found')]
        )
      rescue MissingAppVersion
        OpenStruct.new(
          ok: false,
          errors: [
            error_response(
              'target_app_version',
              'must be specified when userId is blank'
            )
          ]
        )
      end
    end
  end
end
