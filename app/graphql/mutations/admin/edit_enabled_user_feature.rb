module Mutations
  module Admin
    class EditEnabledUserFeature < BaseMutation
      description 'Toggle on and off user features'

      argument :user_id,
               ID,
               required: true,
               description: 'The user ID to update'
      argument :feature,
               String,
               required: true,
               description: 'The user-level feature to toggle on or off'
      argument :enabled,
               Boolean,
               required: false,
               description: 'Value the feature should be toggled to'

      field :user,
            Types::AdminUserType,
            null: true,
            description: 'The user being updated'
      field :errors,
            [Types::ErrorType],
            null: true,
            description:
              'Any errors from attemptying to modify enabled user features'

      def resolve(user_id:, feature:, enabled: true)
        unless current_admin
          return(
            OpenStruct.new(
              account: ::Account.none,
              errors: [error_response('admin', 'must be signed in')]
            )
          )
        end

        user = User.find_by(id: user_id)

        unless user.present?
          return(
            OpenStruct.new(
              user: nil,
              errors: [error_response('user', 'could not be found')]
            )
          )
        end

        user_feature = ::UserFeature.find_by(name: feature)

        unless feature.present? && user_feature.present?
          return(
            OpenStruct.new(
              user: nil,
              errors: [
                error_response('feature', 'no valid feature was passed in')
              ]
            )
          )
        end

        if enabled
          user_feature.enable_for(user: user)
        else
          user_feature.disable_for(user: user)
        end
        OpenStruct.new(user: user.reload, errors: [])
      end
    end
  end
end
