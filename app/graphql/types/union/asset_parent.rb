class Types::Union::AssetParent < Types::Union::Base
  description 'Objects that are the parent of an asset'
  possible_types Types::TransactionType, Types::ProfileType

  def self.resolve_type(object, context)
    if object.is_a? Tran
      Types::TransactionType
    elsif object.is_a? Profile
      Types::ProfileType
    end
  end
end
