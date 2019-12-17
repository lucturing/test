module Mutations
  class CreatePin < BaseMutation
    description 'Creates an authorization pin code for a user'

    argument :pin, Int, required: true

    field :pin, Int, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(pin:)
      return OpenStruct.new(
        pin: nil,
        errors: [error_response('user', 'must be signed in')]
      ) unless current_user

      pin = current_user.pfm_user.device_pins.create(code: pin)

      if pin.persisted?
        OpenStruct.new(
          pin: pin.code,
          errors: []
        )
      else
        OpenStruct.new(
          pin: nil,
          errors: model_errors(pin)
        )
      end
    end
  end
end