module Mutations
  class EditHousehold < BaseMutation
    description 'Edits the properties of a household'

    argument :id,
             ID,
             required: true,
             description: 'The ID of the household being edited'
    argument :name,
             String,
             required: false,
             description: 'The user-facing name of the household'

    field :household, Types::HouseholdType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(id:, name: nil)
      unless current_user
        return(
          OpenStruct.new(
            household: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end
      household = Household.find_by(id: id)

      unless household
        return(
          OpenStruct.new(
            household: nil,
            errors: [error_response('id', 'could not be found')]
          )
        )
      end

      if household.managed_by?(user: current_user)
        household.update(name: name) if name
      elsif household.includes_member?(user: current_user)
        return(
          OpenStruct.new(
            household: household,
            errors: [error_response('user', 'cannot modify this household')]
          )
        )
      else
        return(
          OpenStruct.new(
            household: nil,
            errors: [error_response('id', 'could not be found')]
          )
        )
      end

      return OpenStruct.new(household: household, errors: [])
    end
  end
end
