class Types::Union::TransactionOwnerType < Types::Union::Base
  description 'Objects that are the owners of transfers'
  possible_types Types::UserType, Types::CompanionType

  def self.resolve_type(object, context)
    if object.is_a? User
      Types::UserType
    elsif object.is_a? Companion
      Types::CompanionType
    end
  end
end
