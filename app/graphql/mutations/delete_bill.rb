module Mutations
  class DeleteBill < BaseMutation
    description 'Deletes a bill and cancels any pending bill payments'

    argument :id, ID, required: true

    field :bill, Types::BillType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(id:)
      unless current_user
        return(
          OpenStruct.new(
            bill: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      bill = Bill.find_by(id: id, account_id: current_user.accounts.pluck(:id))

      unless bill
        return(
          OpenStruct.new(
            bill: nil,
            errors: [error_response('id', 'could not be found')]
          )
        )
      end

      Bills::Destroyer.new(bill: bill, user: current_user).process

      if bill.reload.deleted_at.present?
        log_event(
          name: 'bill-deleted',
          source: 'Mutations::DeleteBill',
          data: {
            id: bill.id
          }
        )
        bill
          .account
          .users
          .where.not(id: current_user.id)
          .each do |partner|
            ActivityEvent.create!(
              event: Activity::Bills::Stopped::EVENT,
              user: partner,
              meta: {
                id: bill.id
              }
            )
          end
        OpenStruct.new(bill: bill.reload, errors: [])
      else
        log_event(
          name: 'bill-deletion-failed',
          source: 'Mutations::DeleteBill',
          data: {
            id: bill.id
          }
        )
        OpenStruct.new(
          bill: bill,
          errors: [error_response('id', 'could not be deleted')]
        )
      end
    end
  end
end
