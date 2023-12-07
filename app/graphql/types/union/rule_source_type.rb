class Types::Union::RuleSourceType < Types::Union::Base
  description 'Objects that originated the rules'
  possible_types Types::TransactionType, Types::CardType

  def self.resolve_type(object, context)
    Types::TransactionType if object.is_a? Tran
    Types::CardType if object.is_a? Card
  end
end
