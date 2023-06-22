module Mutations
  class EditAccount < BaseMutation
    description 'Edit account details'

    argument :id, ID, required: true
    argument :bill_reserve_target_in_cents, Integer, required: false
    argument :bill_reserve_window_days, Integer, required: false
    argument :zeta_pay_eligible, Boolean, required: false

    field :account, Types::AccountType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(
      id:,
      bill_reserve_target_in_cents: nil,
      bill_reserve_window_days: nil,
      zeta_pay_eligible: nil
    )
      unless current_user
        return(
          OpenStruct.new(
            account: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end
      account = current_user.accounts.find_by(id: id)

      unless account
        return(
          OpenStruct.new(
            account: nil,
            errors: [error_response('id', 'could not be found')]
          )
        )
      end

      unless zeta_pay_eligible.nil?
        account.zeta_pay_eligible = zeta_pay_eligible
      end

      unless bill_reserve_target_in_cents.nil?
        if account.bill_reserve_target_in_cents != bill_reserve_target_in_cents
          account.bill_reserve_target_in_cents = bill_reserve_target_in_cents

          account.owners.map do |owner|
            next if owner.id == current_user.id
            ::ActivityEvent.create(
              event: Activity::Accounts::BillReserveChanged::EVENT,
              user: owner,
              meta: {
                id: account.id,
                async: true,
                responsible_id: current_user.id
              }
            )
          end
        end
      end

      if bill_reserve_window_days.to_i > 0
        account.update_bill_reserve_window(days: bill_reserve_window_days)
      end

      if account.save && account.saved_change_to_bill_reserve_window_days
        account.owners.map do |owner|
          next if owner.id == current_user.id
          ::ActivityEvent.create(
            event: Activity::Accounts::BillReserveChanged::EVENT,
            user: owner,
            meta: {
              id: account.id,
              async: true,
              responsible_id: current_user.id
            }
          )
        end
      end

      OpenStruct.new(account: account, errors: [])
    end
  end
end
