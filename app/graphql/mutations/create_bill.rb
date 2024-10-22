module Mutations
  class CreateBill < BaseMutation
    description 'Creates recurring (or onetime) bill for an account'

    argument :account_id,
             ID,
             required: true,
             description: 'The account the bill is being tied to'
    argument :amount_in_cents,
             Integer,
             required: true,
             description: 'The amount being billed'
    argument :bill_counterparty_id,
             ID,
             required: false,
             description:
               'The ID of the bill counterparty that should be paid for the bill'
    argument :counterparty_id,
             ID,
             required: false,
             description:
               'The ID of the counterparty that should be paid for an auto-payable bill'
    argument :frequency,
             Types::Enum::BillFrequencyType,
             required: true,
             description: 'The frequency of bill payments'
    argument :day_one,
             Integer,
             required: false,
             description:
               'The first day number of the bill payments relative to the frequency. Weekly should be between 1 and 7, monthly between 1 and 31 (depending on day count)'
    argument :day_two,
             Integer,
             required: false,
             description:
               'The second day number of the bill payments relative to the frequency (2x only). Should between 1 and 31 (depending on day count in the month)'
    argument :month_one,
             Integer,
             required: false,
             description:
               'The month number for the first day when needed for payment scheduling. Between 1-12'
    argument :month_two,
             Integer,
             required: false,
             description:
               'The month number for the second day when needed for payment scheduling. Between 1-12'
    argument :reserve_mode, Types::Enum::BillReserveModeType, required: false
    argument :starts_on,
             String,
             required: false,
             description:
               'The date that the schedule should start from (defaults to today)'
    argument :name, String, required: true, description: 'The name of the bill'
    argument :original_trans_id,
             ID,
             required: false,
             description:
               'The ID of the transaction that the user is basing this bill off of'
    argument :split_data,
             String,
             required: false,
             description:
               'A JSON string of an array of objects specifying the split schema'
    argument :bill_info_name,
             String,
             required: false,
             description: 'The name of the object being promoted from bill info'
    argument :notes,
             String,
             required: false,
             description: 'Any notes about the bill'
    argument :emoji,
             String,
             required: false,
             description: 'An unicode emoji representing the bill'
    argument :original_bill_id,
             ID,
             required: false,
             description: 'The original bill that this bill replaces'
    argument :bill_suggestion_id,
             ID,
             required: false,
             description: 'The ID of a suggested bill promoted to this bill'
    argument :category,
             String,
             required: false,
             description: 'The category chosen for the bill'
    argument :bureau_vendor_id,
             ID,
             required: false,
             description: 'The ID of the bureau vendor of this bill merchant'

    field :bill, Types::BillType, null: true
    field :errors, [Types::ErrorType], null: true
    field :source_tx, Types::TransactionType, null: true

    def resolve(**args)
      unless current_user
        return(
          OpenStruct.new(
            bill: nil,
            errors: [error_response('user', 'must be signed in')],
            source_tx: nil
          )
        )
      end

      creator =
        Bills::Creator.new(
          data: args.except(:bill_info_name),
          user: current_user
        )
      creator.create
      if creator.bill.persisted?
        bill = creator.bill.reload
        bi = current_user.main_account&.bill_info
        if bi
          bi.update(
            data: bi.data.select { |d| d['name'] != args[:bill_info_name] }
          )
        end

        source_tx = bill.source
        log_event(
          name: 'bill-created',
          source: 'Mutations::CreateBill',
          data: {
            id: bill.id
          }
        )
        OpenStruct.new(bill: bill.reload, errors: [], source_tx:)
      else
        log_event(
          name: 'bill-creation-failed',
          source: 'Mutations::CreateBill',
          data: {
            errors: creator.errors.flatten
          }
        )
        OpenStruct.new(
          bill: nil,
          errors:
            creator
              .errors
              .flatten
              .map { |e| error_response(e[:field], e[:error]) },
          source_tx: nil
        )
      end
    end
  end
end
