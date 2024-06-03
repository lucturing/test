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
    rescue TokenId::CardData::TokenIdError => e
      ErrorLog.create(
        location: "#{self.class.name}#tokenized_card_data",
        message: 'Failed to tokenize card data for Astra registration',
        data: {
          card_id: card.id,
          user_id: user.id,
          error: e.message
        }
      )
      @errors << { message: 'Unable to register account for instant transfers' }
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
          user: user,
          internal: true,
          tokenized_card_number: tokenized_card_data.tokenized_pan,
          tokenized_card_security_code: tokenized_card_data.tokenized_cvv,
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

    def tokenized_card_data
      @tokenized_card_data ||=
        TokenId::CardData.tokenize(pan: card.pan, cvv: card.cvv)
    end
  end
end
