module Mutations
  class EditTransaction < BaseMutation
    description 'Edit transaction details'

    argument :id,
             ID,
             required: true, description: 'The id of the transaction to edit'
    argument :name,
             String,
             required: false, description: 'The updated name of the transaction'
    argument :category_id,
             ID,
             required: false,
             description:
               'The ID of the category the transaction should associate with'
    argument :bill_payment_id,
             ID,
             required: false,
             description:
               'The ID of a bill payment to mark paid by this transaction'
    argument :clear_bill_payment,
             Boolean,
             required: false,
             description:
               'Should we un-associate the transaction from the attached bill payment?'
    argument :goal_id,
             ID,
             required: false,
             description: 'The ID of a goal that this transaction should adjust'
    argument :clear_goal_id,
             Boolean,
             required: false,
             description:
               'Should we un-associate the transaction from the attached goal and reverse the ledger?'

    field :transaction, Types::TransactionType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(
      id:,
      name: nil,
      category_id: nil,
      bill_payment_id: nil,
      clear_bill_payment: nil,
      goal_id: nil,
      clear_goal_id: nil
    )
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

      if bill_payment_id.present?
        bp =
          BillPayment.where(account: current_user.accounts, id: bill_payment_id)
        unless goal
          return(
            OpenStruct.new(
              transaction: tx,
              errors: [error_response('bill_payment_id', 'could not be found')]
            )
          )
        end
        tx.bill_payment_id = bill_payment_id
      elsif clear_bill_payment
        tx.bill_payment_id = nil
      end

      tx.save

      if goal_id.present? && tx.goal_id.nil?
        goal = current_user.goals.find_by(goal_id: goal_id)
        unless goal
          return(
            OpenStruct.new(
              transaction: tx,
              errors: [error_response('goal_id', 'could not be found')]
            )
          )
        end
        Transactions::GoalAdjuster.new(tx: tx, goal: goal)
      elsif goal_id.present? && tx.goal_id

      end

      OpenStruct.new(transaction: tx, errors: [])
    end
  end
end
