module Mutations
  class EditTransaction < BaseMutation
    description 'Edit transaction details'

    argument :id, ID, required: true
    argument :name, String, required: false

    field :transaction, Types::TransactionType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(id:, name: nil)
      return OpenStruct.new(
        transaction: nil,
        errors: [error_response('user', 'must be logged in')]
      ) unless current_user

      tx = Transactions::FilteredQuery.new(user: current_user).transactions.find_by(id: id)

      return OpenStruct.new(
        transaction: nil,
        errors: [error_response('id', 'does not exist')]
      ) unless tx

      tx.update(name: name) if name.present?

      OpenStruct.new(transaction: tx, errors: [])
    end
  end
end