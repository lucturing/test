class Types::Union::SubaccountType < Types::Union::Base
  description 'Objects that originated the alert'
  possible_types Types::GoalType, Types::BillReserveType

  def self.resolve_type(object, context)
    if object.is_a? BillReserve
      Types::BillReserveType
    elsif object.is_a? Goal
      Types::GoalType
    end
  end
end
