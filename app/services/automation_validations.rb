module AutomationValidations
  def lookup(d)
    query =
      if d[:to_type] == 'Counterparty'
        # allowed to automate to counterparties owned by owners
        # on the automation's account.
        Counterparty
          .where(creator: automation.account.owners)
          .where.not(context: PaySomeone::Query::CONTEXT)
      elsif d[:to_type] == 'Account'
        # allowed to automate to any zeta accounts of your partners.
        # this supports zetaverse where the individual account owner may not
        # even be on this automation's team.
        # Also allow any account that is open and Zeta Pay eligible.

        # TODO: Do we need to check for a relationship between the creator and
        # the destination account owner when the destination account is Zeta Pay
        # eligible?
        Account
          .open
          .joins(:account_ownerships)
          .where(account_ownerships: { user: creator.me_and_partners })
          .or(Account.open.joins(:account_ownerships).zeta_pay_eligible)
      elsif d[:to_type].in? %w[Subaccount BillReserve Goal]
        # allowed for any automation on the automation's account.
        automation.account.subaccounts
      else
        nil
      end
    query&.find_by(id: d[:to_id])
  end

  def objectified_disbursements
    return @objectified_disbursements if @objectified_disbursements
    @objectified_disbursements =
      disbursements
        .sort_by do |d|
          AutomationDisbursement
            .new(priority: d[:priority] || 0, target: lookup(d))
            .sort_by_params(user: automation.creator)
        end
        .map
        .with_index do |d, i|
          obj = lookup(d)

          unless obj
            @errors << {
              field: 'to_id',
              error:
                "Object with id #{d[:to_id]} not found for type #{d[:to_type]}"
            }
          end

          unless d[:amount_in_cents] && d[:amount_in_cents] > 0
            @errors << {
              field: 'amount_in_cents',
              error:
                "Object with id #{d[:to_id]} for type #{d[:to_type]} must have an amount > 0"
            }
          end

          d[:priority] = i + 1

          if d.is_a?(OpenStruct)
            OpenStruct.new(d.to_h.merge(to: obj))
          else
            d.merge(to: obj)
          end
        end
        .compact
    @objectified_disbursements
  end

  def validate_limits
    checker =
      Automations::LimitChecker.new(
        account: automation.account,
        date: automation.next_predicted_date,
        disbursements: objectified_disbursements
      )
    if checker.errors.present?
      checker.errors.map do |e|
        @errors << { field: 'amount_in_cents', error: e[:amount_in_cents] }
      end
    end
  end
end
