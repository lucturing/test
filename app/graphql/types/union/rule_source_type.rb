class Types::Union::RuleSourceType < Types::Union::Base
  description 'Objects that originated the rules'
  possible_types Types::TransactionType, Types::CardType

  def self.resolve_type(object, context)
    if object.is_a? Tran
      Types::TransactionType
    elsif object.is_a? Card
      Types::CardType
    end
  end
end
