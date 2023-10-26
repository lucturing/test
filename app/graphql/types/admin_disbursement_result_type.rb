module Types
  class AdminDisbursementResultType < Types::BaseObject
    description 'A disbursement and its recommendations for a given automation instance and trigger amount'

    field :id, ID, null: true
    def id
      SecureRandom.uuid
    end

    field :disbursement, Types::DisbursementEffectType, null: true
    field :priority, Integer, null: true
    field :requested_amount, Integer, null: true
    field :recommended_amount, Integer, null: true
    field :next_due_date, GraphQL::Types::ISO8601DateTime, null: true
    def next_due_date
      case object[:disbursement].target
      when BillReserve
        object[:disbursement].target.bill.next_unpaid_due_date
      else
        nil
      end
    end
  end
end
