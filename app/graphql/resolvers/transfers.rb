module Resolvers
  class Transfers < BaseResolver
    type [Types::TransferType], null: true

    argument :obj_type, String, required: false
    argument :obj_id, ID, required: false
    argument :include_all, Boolean, required: false
    argument :exclude_completed, Boolean, required: false
    argument :exclude_book, Boolean, required: false
    argument :account_id, ID, required: false

    def resolve(
      obj_type: nil,
      obj_id: nil,
      include_all: false,
      exclude_completed: false,
      exclude_book: false,
      account_id: nil
    )
      return ::Transfer.none unless current_user

      user_ids = current_user.me_and_partners.map(&:id)
      base =
        if obj_type && obj_id
          ::Transfer
            .where(creator_id: user_ids, from_type: obj_type, from_id: obj_id)
            .or(
              ::Transfer.where(
                creator_id: user_ids,
                to_type: obj_type,
                to_id: obj_id
              )
            )
        else
          ::Transfer.where(creator_id: user_ids)
        end.where(creator_type: 'User').not_canceled

      if account_id.present?
        account = current_user.accounts.find_by(id: account_id)
        base = base.where(account: account)
      end

      base =
        if include_all
          base
        else
          base.unprocessed.where('process_on >= ?', Date.current)
        end

      base =
        if exclude_completed
          base
            .where('process_on >= ?', 1.week.ago)
            .includes(:trans)
            .select { |transfer| transfer.trans.empty? }
        else
          base
        end

      # Concatenate w/automation rollups (payday instances)
      # TODO: Check status of payday instance for cancellation
      paydays = PaydayInstance.where('process_on >= ?', Date.current) || []

      transfers =
        if exclude_book
          base.select { |transfer| !transfer.internal_book? }
        else
          base
        end
      transfers + paydays.map { |payday| PaydayAutomationTransfer.new(payday) }
    end
  end
end
