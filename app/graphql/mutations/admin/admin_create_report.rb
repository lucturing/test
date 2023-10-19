module Mutations
  module Admin
    class AdminCreateReport < BaseMutation
      argument :name, Types::Enum::AdminReportsType, required: true
      argument :date, String, required: true
      argument :report_params, GraphQL::Types::JSON, required: false

      field :ok, Boolean, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(name:, date:, report_params: nil)
        unless current_admin
          return(
            OpenStruct.new(
              admin_note: nil,
              ok: false,
              errors: [error_response('admin', 'must be signed in')]
            )
          )
        end

        report =
          Report.create(
            name: name,
            requester: current_admin,
            generation_date: Date.parse(date),
            params: report_params.presence || {}
          )

        if report.persisted?
          OpenStruct.new(ok: true, errors: [])
        else
          OpenStruct.new(ok: false, errors: model_errors(report))
        end
      end
    end
  end
end
