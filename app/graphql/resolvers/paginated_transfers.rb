module Resolvers
  class PaginatedTransfers < BaseResolver
    type [Types::TransferType], null: true

    argument :obj_id, ID, required: true
    argument :obj_type, String, required: true
    argument :filter, Types::Enum::TransferFilterType, required: true
    argument :page, Integer, required: false
    argument :per_page, Integer, required: false

    def resolve(obj_id:, obj_type:, filter:, page: 1, per_page: 20)
      return ::Transfer.none unless current_user
      return ::Transfer.none unless obj_type == 'Account'

      account = current_user.accounts.find_by(id: obj_id)
      user_ids = account.users.map(&:id)

      base =
        ::Transfer
          .where(creator_id: user_ids, creator_type: 'User')
          .order(created_at: :desc)

      if filter == 'scheduled'
        base.where(processed_at: nil).not_canceled
      elsif filter == 'in_progress'
        base
          .where.not(processed_at: nil)
          .where(status: ::Transfer::SENT_STATUS, transaction_appeared_at: nil)
      elsif filter == 'historical'
        base
          .where.not(status: ['hold', ::Transfer::PENDING_STATUS])
          .paginate(page: page, per_page: per_page)
      end
    end
  end
end
