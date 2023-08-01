module Mutations
  class EditZetaTag < BaseMutation
    description 'Create or issue a ZetaTag for the current user.'

    argument :name, String, required: true

    field :name, String, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(name:)
      unless current_user.present?
        return(
          OpenStruct.new(
            name: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      issuer = ZetaPay::TagIssuer.new(user: current_user, name: name)
      issuer.process
      if issuer.errors.present?
        OpenStruct.new(
          name: nil,
          errors:
            issuer.errors.map do |e|
              error_response(e.keys.first, e.values.first)
            end
        )
      else
        OpenStruct.new(name: issuer.tag.name, errors: [])
      end
    end
  end
end
