# TO BE DEPRECATED - bills will be skipped rather than canceled going forward
module Mutations
  class DeleteBillPayment < BaseMutation
    description 'Cancels a bill payment'

    argument :id, ID, required: true

    field :bill_payment, Types::BillPaymentType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(id:)
      unless current_user
        return(
          OpenStruct.new(
            bill_payment: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      bp =
        BillPayment.find_by(
          id: id,
          account_id: current_user.accounts.pluck(:id),
          canceled_at: nil
        )

      unless bp
        return(
          OpenStruct.new(
            bill_payment: nil,
            errors: [error_response('id', 'could not be found')]
          )
        )
      end

      unless bp.editable?
        return(
          OpenStruct.new(
            bill_payment: nil,
            errors: [
              error_response(
                'id',
                'This bill payment is no longer editable - it has been sent.'
              )
            ]
          )
        )
      end

      if bp.mark_canceled(canceler: current_user)
        log_event(
          name: 'bill-payment-deleted',
          source: 'Mutations::DeleteBillPayment',
          data: {
            id: bp.id
          }
        )
        bp
          .account
          .users
          .where.not(id: current_user.id)
          .each do |partner|
            ActivityEvent.create!(
              event: Activity::Bills::Skipped::EVENT,
              user: partner,
              meta: {
                id: bp.id
              }
            )
          end

        OpenStruct.new(bill_payment: bp, errors: [])
      else
        log_event(
          name: 'bill-payment-deletion-failed',
          source: 'Mutations::DeleteBillPayment',
          data: {
            id: bp.id
          }
        )
        OpenStruct.new(
          bill_payment: bp,
          errors: [
            error_response('id', 'This bill payment could not be canceled')
          ]
        )
      end
    end
  end
end
