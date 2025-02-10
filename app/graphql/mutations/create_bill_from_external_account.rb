module Mutations
  class CreateBillFromExternalAccount < BaseMutation
    description 'Creates recurring bill for an external account that tracks the payments as the account updates'

    argument :external_account_id,
             ID,
             required: true,
             description:
               'The external account (e.g. credit card) the bill is being tied to'
    argument :account_id,
             ID,
             required: true,
             description: 'The zeta account that this bill will be tied to'
    argument :amount_basis,
             Types::Enum::ExternalAccountPaymentBasisType,
             required: true,
             description:
               'The bill payment basis of the credit card balance - options are current, mininum, statement or other'
    argument :amount_in_cents,
             Integer,
             required: false,
             description:
               'The amount to use when `other` is selected as the amount basis.'
    argument :split_data,
             String,
             required: false,
             description:
               'A JSON string of an array of objects specifying the split schema'
    argument :bill_info_name,
             String,
             required: false,
             description: 'The name of the object being promoted from bill info'
    argument :original_bill_id,
             ID,
             required: false,
             description: 'The original bill that this bill replaces'
    argument :name,
             String,
             required: false,
             description: 'The name you want the bill to have'
    argument :next_payment_due_date,
             GraphQL::Types::ISO8601Date,
             required: false,
             description: 'The date you want to override with'
    argument :emoji,
             String,
             required: false,
             description: 'An unicode emoji representing the bill'
    argument :reserve_mode, Types::Enum::BillReserveModeType, required: false

    field :bill, Types::BillType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(
      external_account_id:,
      account_id:,
      amount_basis:,
      amount_in_cents: nil,
      split_data: '',
      bill_info_name: nil,
      original_bill_id: nil,
      reserve_mode: nil,
      name: nil,
      next_payment_due_date: nil,
      emoji: nil
    )
      unless current_user
        return(
          OpenStruct.new(
            bill: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      unless account_id
        return(
          OpenStruct.new(
            bill: nil,
            errors: [error_response('account_id', 'must be present')]
          )
        )
      end
      account = current_user.accounts.find_by(id: account_id)
      unless account
        return(
          OpenStruct.new(
            bill: nil,
            errors: [
              error_response('account_id', 'must be accessible by the user')
            ]
          )
        )
      end

      unless external_account_id
        return(
          OpenStruct.new(
            bill: nil,
            errors: [error_response('external_account_id', 'must be present')]
          )
        )
      end
      external_account =
        current_user.external_accounts.find_by(id: external_account_id)
      unless external_account
        return(
          OpenStruct.new(
            bill: nil,
            errors: [
              error_response(
                'external_account_id',
                'must be accessible by the user'
              )
            ]
          )
        )
      end

      existing_bill = Bill.not_deleted.find_by(
        source: external_account,
        account_id:
      )
      if existing_bill
        return(
          OpenStruct.new(
            bill: existing_bill,
            errors: []
          )
        )
      end

      external_account.update(next_payment_due_date:) if next_payment_due_date

      if external_account.next_payment_due_date.blank?
        return(
          OpenStruct.new(
            bill: nil,
            errors: [
              error_response(
                'amount_basis',
                'It looks like weʼre missing some information from your bank. Please try to link this card again later.'
              )
            ]
          )
        )
      end

      if amount_basis == 'other' && amount_in_cents.to_i < 0
        return(
          OpenStruct.new(
            bill: nil,
            errors: [
              error_response(
                'amount_in_cents',
                'must be a positive amount in cents when choosing a custom amount'
              )
            ]
          )
        )
      end

      creator =
        Bills::CreditCardCreator.new(
          user: current_user,
          external_account:,
          amount_basis:,
          account:,
          amount_in_cents:,
          split_data:,
          original_bill_id:,
          reserve_mode:,
          name:,
          emoji:
        )
      creator.create
      if creator.bill.persisted?
        log_event(
          name: 'bill-created',
          source: 'Mutations::CreateBillFromExternalAccount',
          data: {
            id: creator.bill.id
          }
        )
        OpenStruct.new(bill: creator.bill.reload, errors: [])
      else
        log_event(
          name: 'bill-creation-failed',
          source: 'Mutations::CreateBillFromExternalAccount',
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
              .map { |e| error_response(e[:field], e[:error]) }
        )
      end
    end
  end
end
