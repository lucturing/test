module Mutations
  class MarkAlertsRead < BaseMutation
    description 'Mark specified alerts read by the current user'

    argument :ids,
             [ID],
             required: true,
             description: 'Array of Alert IDs to mark as read'
    argument :mark_all,
             Boolean,
             required: false,
             description: 'If we should mark ALL user alerts as read.'

    field :ok, Boolean, null: true
    field :errors, [Types::ErrorType], null: true
    field :alerts,
          [Types::AlertType],
          null: true,
          description: 'The updated Alerts that have been marked read'

    def resolve(ids:, mark_all: false)
      unless current_user.present?
        return(
          OpenStruct.new(
            ok: false,
            alerts: [],
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      alerts =
        if mark_all
          current_user.alerts.unread
        else
          current_user.alerts.where(id: ids)
        end

      if alerts.blank?
        return(
          OpenStruct.new(
            ok: false,
            alerts: [],
            errors: [error_response('alert', 'could not be found for user')]
          )
        )
      end

      errors = alerts.each(&:read!).flat_map { |a| a.errors.full_messages }

      if errors.present?
        return(
          OpenStruct.new(
            ok: false,
            alerts: [],
            errors: alerts.flat_map { |a| model_errors(a) }
          )
        )
      end

      return OpenStruct.new(ok: true, alerts: alerts, errors: [])
    end
  end
end
