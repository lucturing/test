class Types::Union::AdminResultsType < Types::Union::Base
  description 'Objects exposed via generics'
  possible_types Types::HouseholdType, Types::AdminUserType

  def self.resolve_type(object, context)
    if object.is_a? User
      Types::AdminUserType
    elsif object.is_a? Household
      Types::HouseholdType
    end
  end
end
