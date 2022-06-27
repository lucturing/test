# @todo - remove this once sure its no longer used.
module Resolvers
  class CheckingScheduledView < BaseResolver
    type Types::CheckingScheduledViewType, null: true

    argument :account_id, ID, required: false

    def resolve(account_id:)
      unless current_user
        return OpenStruct.new(transfers: [], check_deposits: [])
      end
      account = current_user.accounts.find_by(id: account_id)
      return OpenStruct.new(transfers: [], check_deposits: []) unless account

      user_ids = [current_user.id, current_user.partner&.id].compact

      transfers =
        ::Transfer
          .where(creator_id: user_ids, from: account)
          .or(::Transfer.where(creator_id: user_ids, to: account))
          .or(
            ::Transfer.where(
              creator_id: user_ids,
              from_type: 'Counterparty',
              to_type: %w[Goal BillReserve]
            )
          )
          .or(
            ::Transfer.where(
              creator_id: user_ids,
              from_type: %w[Goal BillReserve],
              to_type: 'Counterparty'
            )
          )
          .includes(:trans)
          .not_completed

      deposits =
        ::CheckDeposit
          .where(to: account)
          .in_processing
          .includes(:trans)
          .select { |deposit| deposit.trans.empty? }

      OpenStruct.new(transfers: transfers, check_deposits: deposits)
    end
  end
end
