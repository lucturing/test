module Mutations
  class ExpirePossibleTran < BaseMutation
    description 'Archives a Possible Tran object'

    argument :id, ID, required: true, description: 'The ID of the possible Tran'

    field :ok, Boolean, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(id:)
      unless current_user
        return(
          OpenStruct.new(
            ok: false,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      possible_tran =
        PossibleTran.where(account: current_user.accounts).find_by(id: id)

      unless possible_tran
        return(
          OpenStruct.new(
            ok: false,
            errors: [error_response('id', 'could not be found')]
          )
        )
      end

      if possible_tran.update(expired_at: Time.current)
        OpenStruct.new(ok: true, errors: [])
      else
        OpenStruct.new(
          ok: false,
          errors: [error_response('id', 'could not be archived')]
        )
      end
    end
  end
end
