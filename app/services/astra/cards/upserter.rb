# This service is response for getting all Astra cards for a user
# And updating existing counterparties or inserting new ones.
# Because of validations, it is idempotent
module Astra
  module Cards
    class Upserter
      include Astra::Vaultable
      include Astra::Authorizable

      attr_reader :user, :errors, :response

      def initialize(user:)
        @user = user
        @errors = []
      end

      def process
        ensure_authorization
        return false if errors.any?
        return false unless response&.success?

        response
          .data
          .cards
          .map do |card|
            c = OpenStruct.new(card)
            cp = user.counterparties.find_by(astra_id: c.id)
            if cp
              update_counterparty(c, cp)
            else
              begin
                insert_counterparty(c)
              rescue ActiveRecord::RecordNotUnique
                cp = user.counterparties.find_by(astra_id: c.id)
                update_counterparty(c, cp)
              end
            end
          end
      end

      def update_counterparty(card, cp)
        Updater.new(counterparty: cp, card_data: card).process
      end

      def insert_counterparty(card)
        creator =
          Counterparties::ManualCreator.new(
            user: user,
            params: {
              context: 'astra',
              payment_method: 'card',
              astra_id: card.id,
              name: "#{card.first_name} #{card.last_name} Card",
              mask: card.last_four_digits,
              account_type: card.card_type,
              bank_name: card.card_company,
              account_address: {
                street_line_1: card.street_line_1,
                street_line_2: card.street_line_2,
                city: card.city,
                state: card.state,
                postal_code: card.zip_code
              },
              astra_push_enabled: card.push_enabled,
              astra_pull_enabled: card.pull_enabled,
              astra_status: card.status,
              expiration_date:
                Date.parse(
                  "20#{card.expiration_date.split('/')[1]}-#{card.expiration_date.split('/')[0]}-01"
                ),
              astra_address_verified: card.address_verified,
              astra_interchange_category: card.interchange_category,
              astra_removed: card.removed
            }
          )

        creator.process
      end

      def response
        @response ||=
          vault_client.astra_cards_api.all(
            access_token: user.astra_access_token
          )
      end
    end
  end
end

# Example response:

#<OpenStruct address_verified=true, card_company="Visa", card_type="debit", city="Nokesville", created="2024-01-12T22:34:42.125625+00:00", expiration_date="10/24", first_name="Kevin", first_six_digits="400005", id="d8002fee-173a-4a0b-bdd0-718b16869136", interchange_category="", last_four_digits="5556", last_name="Hopkins", pull_enabled=true, push_enabled=true, removed=false, review_status="approved", state="VA", status="approved", street_line_1="10 Something Rd", street_line_2=nil, user_id="7bd64b984fc941ad900823b069afc3df", zip_code="22963">
