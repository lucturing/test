module Astra
  module Cards
    class Creator
      PREPROD_ASTRA_PAN = '5200828282828210'.freeze
      IS_PREPROD = ENV['SERVER_ENV'] == 'preprod'
      include Astra::Vaultable
      include Astra::Authorizable

      attr_reader :user,
                  :internal,
                  :card_data,
                  :use_proxy,
                  :counterparty,
                  :errors,
                  :response

      def initialize(user:, internal: false, **args)
        @user = user
        @internal = internal

        card_number = args[:tokenized_card_number] || args[:card_number]
        card_security_code =
          args[:tokenized_card_security_code] || args[:card_security_code]
        @card_data =
          OpenStruct.new(
            card_number:
              if IS_PREPROD && !args[:added_by_user]
                # Replace the card number with the sandbox number Astra provides
                # https://docs.astra.finance/docs/testing-in-the-sandbox-environment#issuing-test-debit-cards
                PREPROD_ASTRA_PAN
              else
                card_number
              end,
            card_security_code: card_security_code,
            expiration_date:
              Date.parse(args[:expiration_date].to_s).strftime('%m/%y'),
            first_name: args[:first_name],
            last_name: args[:last_name],
            street_line_1: args[:street_line_1],
            street_line_2: args[:street_line_2],
            city: args[:city],
            state: args[:state],
            zip_code: args[:zip_code],
            added_by_user:
              args.key?(:added_by_user) ? args[:added_by_user] : true
          )
        @use_proxy =
          args.key?(:tokenized_card_number) ||
            args.key?(:tokenized_card_security_code)
        @errors = []
        validate
      end

      def validate
        card_data.to_h.each do |k, v|
          next if k.to_s == 'street_line_2'
          if v.nil? || v.to_s.empty?
            @errors << {
              field: k,
              error: "#{k.to_s.humanize.capitalize} is required"
            }
          end
        end
      end

      def process
        return false if errors.any?
        ensure_authorization
        return false if errors.any?

        return false unless response.success?
        d = response.data

        status =
          if ENV['SERVER_ENV'] == 'preprod'
            ENV.fetch('FORCE_ASTRA_CARD_STATUS', d.status)
          else
            d.status
          end

        creator =
          Counterparties::ManualCreator.new(
            user: user,
            params: {
              context: internal ? 'internal' : 'astra',
              payment_method: 'card',
              astra_id: d.id,
              # If use_proxy is true, the card number & CVV are not tokenized and so should not be stored
              tokenized_card_number: use_proxy ? card_data.card_number : nil,
              tokenized_card_security_code:
                use_proxy ? card_data.card_security_code : nil,
              name: "#{d.card_company} #{d.last_four_digits}",
              mask: d.last_four_digits,
              account_type: d.card_type,
              bank_name: d.card_company,
              account_address: {
                street_line_1: d.street_line_1,
                street_line_2: d.street_line_2,
                city: d.city,
                state: d.state,
                postal_code: d.zip_code
              },
              astra_push_enabled: d.push_enabled,
              astra_pull_enabled: d.pull_enabled,
              astra_status: status,
              expiration_date:
                Date.parse(
                  "20#{d.expiration_date.split('/')[1]}-#{d.expiration_date.split('/')[0]}-01"
                ),
              astra_address_verified: d.address_verified,
              astra_interchange_category: d.interchange_category,
              astra_removed: d.removed
            }
          )

        creator.process
        if creator.errors.any?
          @errors.concat(creator.errors)
          return false
        end
        if status == Astra::Utils::FLAGGED_CARD_STATUS
          Canary::Escalations::Cx.notify(
            summary: 'Astra Card marked as Flagged',
            data: {
              counterparty_id: creator.counterparty&.id,
              mask: d.last_four_digits,
              owner: "#{d.first_name} #{d.last_name}"
            }
          )
        end
        @counterparty = creator.counterparty
      end

      def response
        @response ||=
          vault_client
            .astra_cards_api
            .create(
              access_token: user.astra_access_token,
              data: card_data.to_h,
              proxy: use_proxy
            )
            .tap do |r|
              unless r.success?
                ErrorLog.create(
                  location: "#{self.class}#process",
                  message: 'Astra card creation failed',
                  data: {
                    user_id: user.id,
                    card_data: card_data.to_h,
                    response: r.data
                  }
                )
                @errors << {
                  field: :card_number,
                  error:
                    'This card could not be added to your account at this time.'
                }
              end
            end
      end
    end
  end
end

# Example response:

#<OpenStruct address_verified=true,
# card_company="Visa",
# card_type="debit",
# city="Nokesville",
# created="2024-01-12T22:34:42.125625+00:00",
# expiration_date="10/24",
# first_name="Kevin",
# first_six_digits="400005",
# id="d8002fee-173a-4a0b-bdd0-718b16869136",
# interchange_category="",
# last_four_digits="5556",
# last_name="Hopkins",
# pull_enabled=true,
# push_enabled=true,
# removed=false,
# review_status="approved",
# state="VA",
# status="approved",
# street_line_1="10 Something Rd",
# street_line_2=nil,
# user_id="7bd64b984fc941ad900823b069afc3df",
# zip_code="22963">
