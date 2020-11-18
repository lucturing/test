module Mutations
  class EditTransaction < BaseMutation
    description 'Edit transaction details'

    argument :id, ID, required: true
    argument :name, String, required: false
    argument :category_id, ID, required: false

    field :transaction, Types::TransactionType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(id:, name: nil, category_id: nil)
      unless current_user
        return(
          OpenStruct.new(
            transaction: nil,
            errors: [error_response('user', 'must be logged in')]
          )
        )
      end

      tx =
        Transactions::FilteredQuery.new(user: current_user).transactions
          .find_by(id: id)

      unless tx
        return(
          OpenStruct.new(
            transaction: nil, errors: [error_response('id', 'does not exist')]
          )
        )
      end

      if name.present?
        tx.name = name
        tx.name_editor_id = current_user.id
      end

      if category_id.present?
        new_cat = current_user.categories.find_by(id: category_id)
        if new_cat
          tx.category = new_cat
          tx.category_editor_id = current_user.id
        end
      end
      tx.save

      OpenStruct.new(transaction: tx, errors: [])
    end
  end
end
