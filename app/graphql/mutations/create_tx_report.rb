module Mutations
  class CreateTxReport < BaseMutation
    description 'Creates an authorization pin code for a user'

    argument :name, Types::Enum::UserReportType, required: true
    argument :from_date, GraphQL::Types::ISO8601Date, required: true
    argument :to_date, GraphQL::Types::ISO8601Date, required: true
    argument :account_id, ID, required: true

    field :ok, Boolean, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(name:, from_date:, to_date:, account_id:)
      unless current_user
        return(
          OpenStruct.new(
            ok: false,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      account = current_user.accounts.find_by(id: account_id)
      unless account
        return(
          OpenStruct.new(
            ok: false,
            errors: [
              error_response(
                'account_id',
                'That account could not be located. Please contact your concierge for help.'
              )
            ]
          )
        )
      end

      report =
        Report.create(
          requester: current_user,
          name: name,
          start_date: from_date,
          end_date: to_date,
          notify_requester: true,
          generation_date: Date.today,
          params: {
            account_id: account_id
          }
        )

      if report.persisted?
        OpenStruct.new(ok: true, errors: [])
      else
        OpenStruct.new(ok: false, errors: model_errors(report))
      end
    end
  end
end
