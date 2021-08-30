module Mutations
  class ValidateLimit < BaseMutation
    description 'Check if an amount for a type is within the users limit'
    argument :account_id, ID, required: true
    argument :limit_type, Types::Enum::LimitType, required: true
    argument :amount_in_cents, Int, required: true
    argument :date, GraphQL::Types::ISO8601Date, required: false

    field :ok, Boolean, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(
      account_id:,
      limit_type:,
      date: Date.current.iso8601,
      amount_in_cents:
    )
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
            errors: [error_response('account_id', 'could not be found')]
          )
        )
      end

      checker =
        Limits::Checker.new(
          account: account,
          limit_type: limit_type,
          date: Date.parse(date),
          amount_in_cents: amount_in_cents
        )

      return(
        OpenStruct.new(
          ok: true,
          errors:
            checker.errors.map do |err|
              error_response(err.keys[0].to_s, err.values[0])
            end
        )
      )
    end
  end
end
