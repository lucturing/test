module AutomationValidations
  def validate_disbursements
    disbursements.map do |d|
      obj =
        if d[:to_type] == 'Counterparty'
          creator
            .counterparties
            .where.not(context: PaySomeone::Query::CONTEXT)
            .find_by(id: d[:to_id])
        elsif d[:to_type] == 'Account'
          creator.accounts.open.find_by(id: d[:to_id])
        elsif d[:to_type].in? %w[Subaccount BillReserve Goal]
          creator.subaccounts.find_by(
            id: d[:to_id],
            account_id: paycheck.account_id
          )
        else
          nil
        end

      unless obj
        @errors << {
          field: 'to_id',
          error: "Object with id #{d[:to_id]} not found for type #{d[:to_type]}"
        }
      end

      unless d[:amount_in_cents] && d[:amount_in_cents] > 0
        @errors << {
          field: 'amount_in_cents',
          error:
            "Object with id #{d[:to_id]} for type #{d[:to_type]} must have an amount > 0"
        }
      end
    end
  end

  def validate_limits
    checker =
      Paychecks::LimitChecker.new(
        account: paycheck.account,
        date: paycheck.next_predicted_date,
        disbursements: disbursements
      )
    if checker.errors.present?
      checker.errors.map do |e|
        @errors << { field: 'amount_in_cents', error: e[:amount_in_cents] }
      end
    end
  end
end
