module Mutations
  module Admin
    class SendNotification < BaseMutation
      graphql_name 'AdminSendNotification'

      description 'Send the desired notification to a user or users'

      argument :event_name,
               String,
               required: true,
               description: 'The name of the event to trigger an alert for'

      argument :user_id,
               ID,
               required: true,
               description: 'The user to trigger alert for'

      field :ok, Boolean, null: false
      field :errors, [Types::ErrorType], null: true

      def resolve(event_name:, user_id:)
        unless current_admin
          return(
            OpenStruct.new(
              ok: false,
              errors: [error_response('admin', 'must be signed in')]
            )
          )
        end

        user = User.find_by(id: user_id)

        if user.blank?
          return(
            OpenStruct.new(
              ok: false,
              errors: [error_response('user', 'could not be found')]
            )
          )
        end

        case event_name
        when 'upgrade_app'
          ActivityEvent.create!(
            user: user,
            event: Activity::Users::UpgradeApp::EVENT
          )
        else
          return(
            OpenStruct.new(
              ok: false,
              errors: [error_response('event', 'is not supported')]
            )
          )
        end

        OpenStruct.new(ok: true, errors: [])
      end
    end
  end
end
