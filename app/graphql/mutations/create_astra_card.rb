module Mutations
  class CreateAstraCard < BaseMutation
    description 'Creates a card counterparty for Astra'

    argument :card_number, String, required: true
    argument :expiry_month, Int, required: true
    argument :expiry_year, Int, required: true
    argument :cvv, String, required: true
    argument :first_name, String, required: true
    argument :last_name, String, required: true
    argument :street_line_1, String, required: true
    argument :street_line_2, String, required: true
    argument :city, String, required: true
    argument :state, String, required: true
    argument :zip_code, String, required: true

    field :counterparty, Types::CounterpartyType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(
      card_number:,
      expiry_month:,
      expiry_year:,
      cvv:,
      first_name:,
      last_name:,
      street_line_1:,
      street_line_2:,
      city:,
      state:,
      zip_code:
    )
      creator =
        Astra::Cards::Creator.new(
          user: current_user,
          card_number: card_number,
          card_security_code: cvv,
          expiration_date: "#{expiry_year}-#{expiry_month}-01",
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
