module Resolvers
  class Transactions < BaseResolver
    argument :account_id, ID, required: false
    argument :from, String, required: false
    argument :to, String, required: false
    argument :status, Types::Enum::TransStatus, required: false
    argument :ownership, String, required: false
    argument :search, String, required: false

    type [Types::TransactionType], null: true

    def resolve(**args)
      return Tran.none unless current_user
      ::Transactions::FilteredQuery.new(
        user: current_user,
        from: args[:from] ? (DateTime.parse(args[:from]).beginning_of_day rescue nil) : nil,
        to: args[:to] ? (DateTime.parse(args[:to]).end_of_day rescue nil) : nil,
        status: (args[:status] || :all),
        ownership: (args[:ownership] || :all),
        search: args[:search]
      ).transactions
    end
  end
end