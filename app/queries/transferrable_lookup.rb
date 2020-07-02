module TransferrableLookup
  def obj_for_type(type:, id:)
    query =
      if type == 'Counterparty'
        user.counterparties
      elsif type == 'Account'
        user.accounts
      elsif type == 'Goal'
        user.goals
      else
        nil
      end
    query ? query.find_by(id: id) : nil
  end
end
