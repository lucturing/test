module Resolvers
  class PaginatedTransfers < BaseResolver
    type [Types::TransferType], null: true

    argument :obj_id, ID, required: true
    argument :obj_type, String, required: true
    argument :filter, Types::Enum::TransferFilterType, required: true
    argument :page, Integer, required: false
    argument :per_page, Integer, required: false

    def resolve(obj_id:, obj_type:, filter:, page: 1, per_page: 20)
      return ::Transfer.none unless current_user && obj_type == 'Account'

      account = current_user.accounts.find_by(id: obj_id)

      mapped_filter =
        if filter == 'scheduled'
          'current_and_future'
        elsif filter == 'in_progress'
          'pending'
        elsif filter == 'historical'
          'history'
        end

      base =
        ::Transfers::Filtered
          .new(user: current_user, account: account, filter: mapped_filter)
          .transfers
          .where(context: 'transfer')
          .order(process_on: :desc)
          .paginate(page: page, per_page: per_page)
    end
  end
end
