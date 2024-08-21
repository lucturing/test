module Cards
  class RegisterInAstra
    attr_reader :card, :errors

    delegate :user, to: :card
    delegate :profile, to: :user

    def initialize(card:)
      @card = card
      @errors = []
    end

    def process
      if card.internal_counterparty.blank?
        create_internal_counterparty
      elsif card.internal_counterparty.astra_id.blank?
        @errors << {
          internal_counterparty: 'Internal counterparty has no Astra ID'
        }
      end
      card.reload
    end

    private

    def create_internal_counterparty
      if astra_creator.process
        card.update!(internal_counterparty: astra_creator.counterparty)
      else
        @errors += astra_creator.errors
      end
    end

    def astra_creator
      @astra_creator ||=
        Astra::Cards::Creator.new(
          user:,
          internal: true,
          tokenized_card_number: card.tokenized_card_data.pan,
          tokenized_card_security_code: card.tokenized_card_data.cvv,
          expiration_date: card.expiry_date,
          first_name: user.first_name,
          last_name: user.last_name,
          street_line_1: profile.street_address_1,
          street_line_2: profile.street_address_2,
          city: profile.city,
          state: profile.state,
          zip_code: profile.zipcode,
          added_by_user: false
        )
    end
  end
end
