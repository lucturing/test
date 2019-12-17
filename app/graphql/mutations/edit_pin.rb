module Mutations
  class EditPin < BaseMutation
    description 'Edit an authorization pin code for the logged in user'

    argument :pin, Int, required: true
    argument :new_pin, Int, required: true

    field :pin, Int, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(pin:, new_pin:)
      return OpenStruct.new(
        pin: nil,
        errors: [error_response('user', 'must be signed in')]
      ) unless current_user

      pin = current_user.pfm_user.device_pins.find_by(code: pin)

      return OpenStruct.new(
        pin: nil,
        errors: [error_response('pin', 'could not be found')]
      ) unless pin

      if pin.update(code: new_pin)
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