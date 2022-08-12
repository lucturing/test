module Resolvers
  class BillHistory < BaseResolver
    argument :bill_id, ID, required: true
    argument :page, Integer, required: false
    argument :per_page, Integer, required: false

    type Types::BillHistoryType, null: true

    def resolve(bill_id:, page: 1, per_page: 3)
      return nil unless current_user

      bill = current_user.bills.find_by(id: bill_id)
      return nil unless bill

      OpenStruct.new(page: page, per_page: per_page, items: [])
    end
  end
end
