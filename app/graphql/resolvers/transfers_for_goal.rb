module Resolvers
  class TransfersForGoal < BaseResolver
    type [Types::TransferType], null: true

    argument :goal_id,
             ID,
             required: false,
             description: 'The ID of the goal to retrieve transfers for'

    def resolve(goal_id:)
      return ::Transfer.none unless current_user

      goal = current_user.goals.find_by(id: goal_id)
      return ::Transfer.none unless goal

      user_ids = goal.account.owners.map(&:id)

      base =
        ::Transfer
          .where(
            creator_id: user_ids,
            from_type: %w[Counterparty Account],
            to_type: 'Goal',
            to_id: goal_id
          )
          .or(
            ::Transfer.where(
              creator_id: user_ids,
              to_type: %w[Counterparty Account],
              from_type: 'Goal',
              from_id: goal_id
            )
          )
      base = base.where.not(recurring_transfer_id: nil)

      base =
        base
          .unprocessed
          .where('process_on >= ?', 1.week.ago)
          .includes(:disbursements, :trans)
          .to_a

      base =
        base.select do |xfer|
          return false if xfer.trans.present?
          xfer.disbursements.present? ? xfer.for_goal?(id: goal_id) : true
        end

      base <<
        ::Transfer
          .unprocessed
          .where('process_on >= ?', 1.week.ago)
          .where(
            creator_id: user_ids,
            from_type: 'Counterparty',
            to: goal.account.id
          )
          .select do |xfer|
            xfer.disbursements.empty? ? false : xfer.for_goal?(id: goal_id)
          end

      base.flatten
    end
  end
end
