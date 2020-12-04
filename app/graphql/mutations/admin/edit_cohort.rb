module Mutations
  module Admin
    class EditCohort < BaseMutation
      description 'Edit a cohort'

      argument :id, ID, required: true
      argument :features, [String], required: false
      argument :active, Boolean, required: false

      field :cohort, Types::CohortType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(id:, features: nil, active: nil)
        unless current_admin
          return(
            OpenStruct.new(
              cohort: nil,
              errors: [error_response('admin', 'must be signed in')]
            )
          )
        end
        cohort = Cohort.find_by(id: id)
        unless cohort
          return(
            OpenStruct.new(
              cohort: nil, errors: [error_response('id', 'does not exist')]
            )
          )
        end

        cohort.update_features(features) if features != nil # allow empty array

        cohort.update(active: active) if active != nil

        AdminLog.create(
          action: 'Mutations::Admin::EditCohort',
          params: { id: id, features: features },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser),
          conversation_id: context.dig(:log_params, :conversation_id)
        )

        OpenStruct.new(cohort: cohort, errors: [])
      end
    end
  end
end
