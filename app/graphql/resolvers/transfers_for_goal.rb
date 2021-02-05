module Resolvers
  class TransfersForGoal < BaseResolver
    type [Types::TransferType], null: true

    argument :goal_id,
             ID,
             required: false,
             description: 'The ID of the goal to retrieve transfers for'

    def resolve(goal_id:)
      return ::Transfer.none unless current_user

      user_ids = [current_user.id, current_user.partner&.id].compact

      base =
        ::Transfer.where(
          creator_id: user_ids,
          from_type: %w[Counterparty Account],
          to_type: 'Goal',
          to_id: goal_id
        ).or(
          ::Transfer.where(
            creator_id: user_ids,
            to_type: %w[Counterparty Account],
            from_type: 'Goal',
            from_id: goal_id
          )
        )
      binding.pry
      base =
        base.unprocessed.where('process_at >= ?', 1.week.ago).includes(
          :disbursements,
          :trans
        )
      base =
        base.select do |xfer|
          return false if xfer.trans.present?
          if xfer.disbursements.present?
            xfer.disbursements.first.effects.map { |e| e['to_type'] }.uniq ==
              %w[Goal]
          else
            false
          end
        end
    end
  end
end
