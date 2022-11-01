### DEPRECATED ###
##################
module Resolvers
  class TransfersIndexView < BaseResolver
    argument :filter,
             String,
             required: false,
             description:
               "What filter set to return - options are 'current_and_future' or 'history'"
    argument :version,
             Integer,
             required: false,
             description: 'What version of results to display (1 or 2)'
    argument :account_id, ID, required: false

    type [Types::TransferType], null: true

    def resolve(filter: 'current_and_future', version: 1, account_id: nil)
      return ::Transfer.none unless current_user

      account =
        if account_id
          current_user.accounts.find_by(id: account_id)
        else
          current_user.main_account
        end

      return Transfer.none if account.blank?

      if version == 2
        if insufficient_app_version && filter == 'current_and_future'
          # current_and_future needs to include pending and future b/c tech debt
          return(
            ::Transfers::Filtered
              .new(
                user: current_user,
                account: account,
                filter: 'current_and_future'
              )
              .transfers
              .where(context: 'transfer') +
              ::Transfers::Filtered
                .new(user: current_user, account: account, filter: 'pending')
                .transfers
                .where(context: 'transfer')
          )
        else
          return(
            ::Transfers::Filtered
              .new(user: current_user, account: account, filter: filter)
              .transfers
              .where(context: 'transfer')
          )
        end
      end

      user_ids = [current_user.id, current_user.partner&.id].compact
      ids =
        ::Transfer
          .where(creator_id: user_ids, status: %w[hold pending processing sent])
          .where('process_on >= ?', 1.week.ago)
          .includes(:trans)
          .map { |transfer| transfer.trans.empty? ? transfer.id : nil }
          .compact

      ids <<
        ::Transfer
          .where(creator_id: user_ids, status: %w[error returned])
          .where('processed_at >= ?', 10.days.ago)
          .pluck(:id)

      ids <<
        ::Transfer
          .where(
            creator_id: user_ids,
            status: %w[canceled],
            canceled_by_user: false
          )
          .where('processed_at >= ?', 10.days.ago)
          .pluck(:id)

      ::Transfer.where(id: ids.flatten, context: 'transfer')
    end

    def insufficient_app_version
      !Users::AppVersionGate.new(
        required_version: '4.4.5',
        user_version: current_app_version
      ).access_permitted?
    end
  end
end
