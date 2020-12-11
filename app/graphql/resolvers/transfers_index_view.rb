module Resolvers
  class TransfersIndexView < BaseResolver
    type [Types::TransferType], null: true

    def resolve
      return Transfer.none unless current_user

      user_ids = [current_user.id, current_user.partner&.id].compact
      ids =
        Transfer.where(
          creator_id: user_ids, status: %w[hold pending processing sent]
        ).where('process_at >= ?', 1.week.ago).includes(:trans)
          .map { |transfer| transfer.trans.empty? ? transfer.id : nil }.compact

      ids <<
        Transfer.where(creator_id: user_ids, status: %w[error returned]).where(
          'processed_at >= ?',
          10.days.ago
        ).pluck(:id)

      ids <<
        Transfer.where(
          creator_id: user_ids, status: %w[canceled], canceled_by_user: false
        ).where('processed_at >= ?', 10.days.ago).pluc(:id)

      Transfer.where(id: ids.flatten)
    end
  end
end
