class Types::Union::AdminResultsType < Types::Union::Base
  description 'Objects exposed via generics'
  possible_types Types::AdminHouseholdType, Types::AdminUserType

  def self.resolve_type(object, context)
    if object.is_a? User
      Types::AdminUserType
    elsif object.is_a? Household
      Types::AdminHouseholdType
    end
  end
end
