module Mutations
  class CreateAstraCard < BaseMutation
    description 'Creates a card counterparty for Astra'

    argument :tokenized_card_number, String, required: true
    argument :tokenized_cvv, String, required: true
    argument :expiry_month, Integer, required: true
    argument :expiry_year, Integer, required: true
    argument :first_name, String, required: true
    argument :last_name, String, required: true
    argument :street_line_1, String, required: true
    argument :street_line_2, String, required: false
    argument :city, String, required: true
    argument :state, String, required: true
    argument :zip_code, String, required: true

    field :counterparty, Types::CounterpartyType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(
      tokenized_card_number:,
      tokenized_cvv:,
      expiry_month:,
      expiry_year:,
      first_name:,
      last_name:,
      street_line_1:,
      street_line_2: nil,
      city:,
      state:,
      zip_code:
    )
      if current_user.nil?
        return(
          OpenStruct.new(
            counterparty: nil,
            errors: [error_response(:user, 'must be signed in')]
          )
        )
      end

      creator =
        Astra::Cards::Creator.new(
          user: current_user,
          tokenized_card_number: tokenized_card_number,
          tokenized_card_security_code: tokenized_cvv,
          expiration_date: Date.new(expiry_year, expiry_month, 1),
          first_name: first_name,
          last_name: last_name,
          street_line_1: street_line_1,
          street_line_2: street_line_2,
          city: city,
          state: state,
          zip_code: zip_code,
          added_by_user: true
        )

      creator.process

      if creator.errors.empty? && creator.counterparty&.id.present?
        OpenStruct.new(counterparty: creator.counterparty, errors: [])
      else
        OpenStruct.new(
          counterparty: nil,
          errors:
            creator.errors.map { |e| error_response(e[:field], e[:error]) }
        )
      end
    end
  end
end
