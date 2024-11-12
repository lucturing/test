module Mutations
  class EditTransaction < BaseMutation
    description 'Edit transaction details'

    argument :id,
             ID,
             required: true,
             description: 'The id of the transaction to edit'
    argument :name,
             String,
             required: false,
             description: 'The updated name of the transaction'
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
    argument :bill_id,
             ID,
             required: false,
             description:
               '[DEPRECATED] - use subaccount_id. The ID of a bill to associate with the transaction'
    argument :clear_bill_payment,
             Boolean,
             required: false,
             description:
               'Should we un-associate the transaction from the attached bill payment?'
    argument :goal_id,
             ID,
             required: false,
             description:
               '[DEPRECATED] - use subaccount_id.  The ID of a goal that this transaction should adjust'
    argument :clear_goal,
             Boolean,
             required: false,
             description:
               '[DEPRECATED] - use clear_subaccount.  Should we un-associate the transaction from the attached goal and reverse the ledger?'
    argument :ikey, ID, required: false, description: 'Idempotency key'
    argument :subaccount_id,
             ID,
             required: false,
             description:
               'The ID of a subaccount that this transaction should adjust'
    argument :clear_subaccount,
             Boolean,
             required: false,
             description:
               'Should we un-associate the transaction from the attached subaccount and reverse the ledger?'
    argument :envelope_amount_in_cents,
             Integer,
             required: false,
             description: 'The amount attributed to the (optional) envelope'

    field :transaction, Types::TransactionType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(
      id:,
      name: nil,
      category_id: nil,
      bill_payment_id: nil,
      bill_id: nil,
      clear_bill_payment: nil,
      goal_id: nil,
      subaccount_id: nil,
      clear_goal: nil,
      clear_subaccount: nil,
      ikey: nil,
      envelope_amount_in_cents: nil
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
        Transactions::FilteredQuery
        .new(user: current_user)
        .transactions
        .find_by(id:)

      unless tx
        return(
          OpenStruct.new(
            transaction: nil,
            errors: [error_response('id', 'does not exist')]
          )
        )
      end
      if ikey
        ikey =
          begin
            IdempotencyKey.create(
              key: ikey,
              location: self.class.name,
              user_id: current_user.id
            )
          rescue ActiveRecord::RecordNotUnique
            nil
          end
        unless ikey&.persisted?
          return OpenStruct.new(transaction: tx, errors: [])
        end
      end

      new_bill_payment_id = if bill_payment_id.present?
                              bill_payment_id
                            elsif bill_id.present?
                              ::Transactions::BillAssignment.new(
                                transaction: tx,
                                bill: current_user.bills.find_by(id: bill_id)
                              ).matching_payment&.id
                            elsif subaccount_id.present?
                              subaccount = tx.account.subaccounts.find_by(id: subaccount_id)
                              if subaccount.is_a?(BillReserve)
                                ::Transactions::BillAssignment.new(
                                  transaction: tx,
                                  bill: subaccount.bill
                                ).matching_payment&.id
                              end
                            end

      editor =
        Transactions::Editor.new(
          tx:,
          params: {
            name:,
            category_id:,
            bill_payment_id: new_bill_payment_id,
            clear_bill_payment:,
            subaccount_id: subaccount_id || goal_id,
            clear_subaccount: clear_subaccount || clear_goal,
            envelope_amount_in_cents:
          },
          editor: current_user,
          legacy_for_goal: goal_id.present? || clear_goal.present?
        )

      editor.process

      # need to totally re-instantiate to make sure the memoized rule data is reloaded
      # normal tx.reload doesnt reload it
      tx = Tran.find_by(id: tx.id)

      if subaccount_id.present? && tx.subaccount_id.to_s != subaccount_id.to_s
        ErrorLog.create(
          source: tx,
          location: "#{self.class}#resolve",
          data: {
            id: tx.id,
            subaccount_id:,
            editor_errors: editor.errors
          },
          message: 'Transaction was not assigned to the correct subaccount'
        )
      end

      if editor.errors.empty?
        OpenStruct.new(transaction: tx, errors: [])
      else
        OpenStruct.new(
          transaction: tx,
          errors:
            editor
              .errors
              .flatten
              .map { |e| error_response(e[:field], e[:error]) }
        )
      end
    end
  end
end
