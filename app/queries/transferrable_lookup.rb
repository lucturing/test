module TransferrableLookup
  def obj_for_type(type:, id:)
    query =
      if type == 'Counterparty'
        if @obj.try(:context) == PaySomeone::Query::CONTEXT
          Counterparty.where(creator: user.me_and_partners.map(&:id))
        else
          user.counterparties
        end
      elsif type == 'Account'
        user.accounts
      elsif type.in? %w[Subaccount BillReserve]
        user.subaccounts
      elsif type == 'Goal'
        user.goals
      else
        nil
      end
    query ? query.find_by(id: id) : nil
  end
end
