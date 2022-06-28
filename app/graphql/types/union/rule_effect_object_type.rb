class Types::Union::RuleEffectObjectType < Types::Union::Base
  description 'Objects that a rule applies'
  possible_types Types::GoalType,
                 Types::BillReserveType,
                 Types::CategoryType,
                 Types::BillType

  def self.resolve_type(object, context)
    if object.is_a? Goal
      Types::GoalType
    elsif object.is_a? BillReserve
      Types::BillReserveType
    elsif object.is_a? Bill
      Types::BillType
    elsif object.is_a? Category
      Types::CategoryType
    end
  end
end
