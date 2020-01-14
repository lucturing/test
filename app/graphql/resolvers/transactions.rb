module Resolvers
  class Transactions < BaseResolver
    argument :account_id, ID, required: false
    argument :from, String, required: false
    argument :to, String, required: false
    argument :status, Types::Enum::TransStatus, required: false

    type [Types::AccountType], null: true

    def resolve(**args)
      return Tran.none unless current_user
      binding.pry
      ::Transactions::FilteredQuery.new(
        user: current_user,
        from: args[:from] ? (DateTime.parse(args[:from]) rescue nil) : nil,
        to: args[:to] ? (DateTime.parse(args[:to]) rescue nil) : nil,
        status: (args[:status] || :all)
      ).transactions
    end
  end
end