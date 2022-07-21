module Mutations
  class SkipBillPayment < BaseMutation
    description 'Skips a bill payment'

    argument :id, ID, required: true
    argument :revert, Boolean, required: false

    field :bill_payment, Types::BillPaymentType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(id:, revert: false)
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

      if bp.payable? && bp.skipped? && revert
        return(
          OpenStruct.new(
            bill_payment: nil,
            errors: [
              error_response('id', 'This bill payment cannot be un-skipped.')
            ]
          )
        )
      end

      unless bp.editable?
        return(
          OpenStruct.new(
            bill_payment: nil,
            errors: [
              error_response('id', 'This bill payment is no longer editable.')
            ]
          )
        )
      end

      performed_action =
        revert ? bp.mark_unskipped : bp.mark_skipped(skipped_by: current_user)

      if performed_action
        log_event(
          name: 'bill-payment-skipped',
          source: self.class.name,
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
          name: 'bill-payment-skip-failed',
          source: self.class.name,
          data: {
            id: bp.id
          }
        )
        OpenStruct.new(
          bill_payment: bp,
          errors: [
            error_response(
              'id',
              "This bill payment could not be #{revert ? 'un-' : ''}skipped."
            )
          ]
        )
      end
    end
  end
end
