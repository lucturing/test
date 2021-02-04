module Mutations
  class RemediateBillPayment < BaseMutation
    description 'Force a bill payment with a past due send date but upcoming due date to register for autopay'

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
        ::BillPayment.where(account_id: current_user.accounts.pluck(:id))
          .find_by(id: id)

      unless bp
        return(
          OpenStruct.new(
            bill_payment: nil,
            errors: [error_response('id', 'could not be found')]
          )
        )
      end

      unless bp.eligible_for_remediation?
        return(
          OpenStruct.new(
            bill_payment: nil,
            errors: [
              error_response('id', 'Cannot be brought online for payment')
            ]
          )
        )
      end

      bp.update(
        send_date: 1.day.from_now.to_date, canceled_at: nil, canceler: nil
      )
      BillPayments::Registerer.new(payment: bp).process(retry_date_errors: true)

      OpenStruct.new(bill_payment: bp, errors: [])
    end
  end
end
