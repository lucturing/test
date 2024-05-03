module TransferrableLookup
  def obj_for_type(type:, id:, direction: nil, is_automation: false)
    query =
      if type == 'Counterparty'
        if @obj.try(:context) == PaySomeone::Query::CONTEXT ||
             (direction == :to && is_automation)
          # you can paysomeone or automation ach TO any counterparty
          # added by the user or their partners
          Counterparty.where(creator: user.me_and_partners)
        else
          # you can only pull funds FROM a counterparty you own
          user.counterparties
        end
      elsif type == 'Account'
        if direction == :to
          # you can automate or send $ TO any account you or your household partners own
          Account
            .joins(:account_ownerships)
            .where(
              account_ownerships: {
                user: user.households.map(&:members).flatten.uniq
              }
            )
        else
          # you can only pull funds FROM your own accounts or push funds TO
          # your own accounts outside of Automation+
          user.accounts
        end
      elsif type.in? %w[Subaccount BillReserve Goal]
        # you can internal/external book funds to any subaccount account
        # on your accounts
        user.subaccounts
      else
        nil
      end
    query&.find_by(id: id)
  end
end
