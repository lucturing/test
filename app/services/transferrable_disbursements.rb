module TransferrableDisbursements
  def create_disbursements
    return true unless data.disbursements.present?
    effects = []

    data.disbursements.map do |disburse|
      next if disburse[:to_type] == 'Counterparty'
      to_obj = obj_for_type(type: disburse[:to_type], id: disburse[:to_id])
      next if !to_obj
      effects <<
        {
          amount_in_cents: disburse[:amount_in_cents],
          to_type: disburse[:to_type],
          to_id: disburse[:to_id]
        }
    end

    if effects.present?
      if effects.map { |e| e[:amount_in_cents] }.sum <= obj.amount_in_cents
        obj.disbursements.create(creator: user, effects: effects)
      else
        @errors <<
          [
            {
              disbursements: {
                field: 'amount_in_cents',
                error: 'Exceeds the amount for the transfer'
              }
            }
          ]
      end
    end
  end
end
