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
    argument :clear_goal,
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
      clear_goal: nil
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

      if bill_payment_id.present? && !tx.bill_payment_id
        bp =
          BillPayment.find_by(
            account: current_user.accounts, id: bill_payment_id
          )
        unless bp
          return(
            OpenStruct.new(
              transaction: tx,
              errors: [error_response('bill_payment_id', 'could not be found')]
            )
          )
        end

        if bp.trans.present?
          return(
            OpenStruct.new(
              transaction: tx,
              errors: [
                error_response(
                  'bill_payment_id',
                  'is already associated with a transaction'
                )
              ]
            )
          )
        end

        if bp.tp_id
          return(
            OpenStruct.new(
              transaction: tx,
              errors: [
                error_response(
                  'bill_payment_id',
                  'was directly paid and cannot be associated manually'
                )
              ]
            )
          )
        end

        if tx.update(bill_payment_id: bill_payment_id)
          unless bp.transaction_appeared_at
            bp.update(transaction_appeared_at: Time.now.utc)
          end
        end
      elsif clear_bill_payment
        bp = tx.bill_payment
        if bp.tp_id
          return(
            OpenStruct.new(
              transaction: tx,
              errors: [
                error_response(
                  'bill_payment_id',
                  'cannot be unassociated from a directly paid bill payment'
                )
              ]
            )
          )
        end
        if tx.update(bill_payment_id: nil)
          bp.update(transaction_appeared_at: nil)
        end
      end

      tx.save

      if goal_id.present? && tx.goal_id.nil?
        if tx.credit?
          return(
            OpenStruct.new(
              transaction: tx,
              errors: [
                error_response(
                  'id',
                  "Credit transactions can't be applied to a goal. Please transfer funds instead."
                )
              ]
            )
          )
        end
        goal = current_user.goals.find_by(id: goal_id)
        unless goal
          return(
            OpenStruct.new(
              transaction: tx,
              errors: [
                error_response('goal_id', 'That goal could not be found')
              ]
            )
          )
        end
        adj = Transactions::GoalAdjuster.new(tx: tx, goal: goal)
        adj.apply
        if adj.errors.present?
          return(
            OpenStruct.new(
              transaction: tx,
              errors:
                adj.errors.map do |err|
                  error_response(err.keys[0].to_s, err.values[0])
                end
            )
          )
        end
        tx.reload
      elsif goal_id.present? && tx.goal_id && goal_id.to_s != tx.goal_id
        return(
          OpenStruct.new(
            transaction: tx,
            errors: [
              error_response(
                'goal_id',
                'Transaction is already associated with a goal'
              )
            ]
          )
        )
      elsif clear_goal && tx.goal_id
        if tx.transfer_id || tx.credit?
          return(
            OpenStruct.new(
              transaction: tx,
              errors: [
                error_response(
                  'goal_id',
                  "You can't unassociate from that goal. This transaction is from a transfer to that goal."
                )
              ]
            )
          )
        end
        adj = Transactions::GoalAdjuster.new(tx: tx, goal: tx.goal)
        adj.revert
        if adj.errors.present?
          return(
            OpenStruct.new(
              transaction: tx,
              errors:
                adj.errors.map do |err|
                  error_response(err.keys[0].to_s, err.values[0])
                end
            )
          )
        end
        tx.reload
      end

      OpenStruct.new(transaction: tx, errors: [])
    end
  end
end
