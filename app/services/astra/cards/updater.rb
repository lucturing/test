module Astra
  module Cards
    class Updater
      include Astra::Vaultable
      include Astra::Authorizable

      attr_reader :counterparty, :card_data, :errors, :response

      def initialize(counterparty:, card_data: nil)
        @counterparty = counterparty
        @card_data = card_data
        @errors = []
      end

      def user
        counterparty.creator
      end

      def process
        d =
          unless card_data && card_data.keys.present?
            ensure_authorization
            return false if errors.any?
            return false unless response&.success?

            response.data
          else
            card_data
          end

        # This has been deleted on astra side.
        run_deletion = d.removed && !counterparty.astra_removed

        status =
          if ENV['SERVER_ENV'] == 'preprod'
            ENV.fetch('FORCE_ASTRA_CARD_STATUS', d.status)
          else
            d.status
          end

        if counterparty.astra_status != Astra::Utils::FLAGGED_CARD_STATUS &&
             status == Astra::Utils::FLAGGED_CARD_STATUS
          # going from unflagged to flagged

          Canary::Escalations::Cx.notify(
            summary: 'Astra Card marked as Flagged',
            data: {
              counterparty_id: creator.counterparty&.id,
              mask: d.last_four_digits,
              owner: "#{d.first_name} #{d.last_name}"
            }
          )
        elsif counterparty.astra_status == Astra::Utils::FLAGGED_CARD_STATUS &&
              status == Astra::Utils::REJECTED_CARD_STATUS
          # got rejected
          ActivityEvent.create(
            event: Activity::Astra::ReviewRejected::EVENT,
            user: counterparty.creator,
            meta: {
              id: counterparty.id,
              async: true
            }
          )
        elsif counterparty.astra_status == Astra::Utils::FLAGGED_CARD_STATUS &&
              status == Astra::Utils::ACTIVE_CARD_STATUS
          # got approved
          ActivityEvent.create(
            event: Activity::Astra::ReviewApproved::EVENT,
            user: counterparty.creator,
            meta: {
              id: counterparty.id,
              async: true
            }
          )
        end

        counterparty.update(
          astra_push_enabled: d.push_enabled,
          astra_pull_enabled: d.pull_enabled,
          astra_status: status,
          astra_address_verified: d.address_verified,
          astra_interchange_category: d.interchange_category,
          astra_removed: d.removed
        )

        if run_deletion
          Counterparties::Destroyer.new(
            counterparty: counterparty,
            user: counterparty.creator
          ).process
        end
      end

      def response
        @response ||=
          vault_client.astra_cards_api.get(
            access_token: user.astra_access_token,
            id: counterparty.astra_id
          )
      end
    end
  end
end

# Example response:

#<OpenStruct address_verified=true, card_company="Visa", card_type="debit", city="Nokesville", created="2024-01-12T22:34:42.125625+00:00", expiration_date="10/24", first_name="Kevin", first_six_digits="400005", id="d8002fee-173a-4a0b-bdd0-718b16869136", interchange_category="", last_four_digits="5556", last_name="Hopkins", pull_enabled=true, push_enabled=true, removed=false, review_status="approved", state="VA", status="approved", street_line_1="10 Something Rd", street_line_2=nil, user_id="7bd64b984fc941ad900823b069afc3df", zip_code="22963">
