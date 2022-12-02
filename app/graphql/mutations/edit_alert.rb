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
            alert: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      alerts = Alert.where(id: id.to_s.split(','))

      unless alerts.present?
        return(
          OpenStruct.new(
            alert: nil,
            errors: [error_response('id', 'could not be found')]
          )
        )
      end

      case action
      when 'dismiss'
        alerts.each do |a|
          if is_for_conversation?(a)
            ::Alerts::Comment.new(
              user: current_user,
              comment: a.source.comments.first,
              alert: a
            ).dismiss
          else
            a.dismiss!
          end
        end
      when 'action'
        alerts.each do |a|
          if is_for_conversation?(a)
            ::Alerts::Comment.new(
              user: current_user,
              comment: a.source.comments.first,
              alert: a
            ).action
          else
            a.action!
          end
        end
      when 'delete'
        alerts.each do |a|
          if is_for_conversation?(a)
            ::Alerts::Comment.new(
              user: current_user,
              comment: a.source.comments.first,
              alert: a
            ).delete
          else
            a.delete!
          end
        end
      end

      OpenStruct.new(alert: alerts.first, errors: [])
    end

    private

    def is_for_conversation?(alert)
      alert.source.is_a?(Conversation) &&
        current_user.cohort_features.include?('alert_rollups_v2')
    end
  end
end
