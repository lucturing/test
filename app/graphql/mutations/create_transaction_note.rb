module Mutations
  class CreateTransactionNote < BaseMutation
    description 'Creates a note about a source'

    argument :body, String, required: true, description: 'What the note says'
    argument :transaction_id,
             ID,
             required: true, description: 'The ID of the source transaction'

    field :transaction, Types::TransactionType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(body:, transaction_id:)
      unless current_user
        return(
          OpenStruct.new(
            transaction: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      t =
        Tran.find_by(
          account_id: current_user.accounts.map(&:id), id: transaction_id
        )

      unless t
        return(
          OpenStruct.new(
            transaction: nil,
            errors: [error_response('transaction_id', 'could not be found')]
          )
        )
      end
      t.notes.create(body: body, creator: current_user)

      return OpenStruct.new(transaction: t, errors: [])
    end
  end
end
