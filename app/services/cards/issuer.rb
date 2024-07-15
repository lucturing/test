module Cards
  class Issuer
    include ApplicationHelper
    attr_reader :card_issue_record,
                :card,
                :response,
                :override_active_check,
                :errors

    delegate :user,
             :account,
             :card_product,
             :template,
             :companion,
             to: :card_issue_record
    alias cir card_issue_record

    def initialize(card_issue_record:, override_active_check: false)
      @card_issue_record = card_issue_record
      @override_active_check = override_active_check
      @errors = []
    end

    def owner_id
      @owner_id ||=
        if companion.present?
          companion.external_id
        else
          user.owner_id_for_account(account)
        end
    end

    def process
      return false unless card_issue_record
      if card_issue_record.reload.disable_processing?
        raise DoNotProcessError.new
      end
      raise MissingUserError.new unless user && owner_id
      raise MissingAccountError.new unless account && account.tp_id

      unless override_active_check
        if Card
             .not_canceled
             .where(
               user: user,
               account: account,
               card_product: card_product,
               companion: companion
             )
             .exists? && card_product&.modality != 'virtual'
          return true
        end
      end

      begin
        issue
      rescue Treasury::Errors::CardIssueError => e
        if cir.created_at <= 5.minutes.ago
          Raven.capture_message(
            e.message,
            extra: {
              card_issue_record_id: cir.id
            }
          )
        end
      end
    end

    def issuance_params
      {
        person_id: owner_id,
        account_id: cir.account.tp_id,
        card_product_id: card_product.external_id
      }
    end

    def issue_upstream
      @response =
        account.vault_client.card_api.create(
          params: issuance_params,
          idempotency_key: cir.idempotency_key
        )
    end

    def issue
      issue_upstream
      if response && response.data&.id.present?
        @card = create_card(response.data)
        if @card && @card.persisted?
          cir.update(processed_at: Time.now.utc)
        else
          unless ENV['SERVER_ENV'] == 'preprod'
            raise Treasury::Errors::CardIssueError.new(
                    "Card could not be issued for #{companion.present? ? 'Companion' : 'Owner'} #{
                      owner_id
                    }, CIR: #{cir.id}"
                  )
          end
        end
      elsif response.status == 202
        # issued, but idempotence triggered
        sync_cards
      elsif response.status == 400
        if response&.data&.error.to_s.downcase.include?(
             'exceeds active card limit'
           )
          @errors << {
            error:
              'You have reached the maximum number of active cards for this account. Please contact Concierge.'
          }
        end
        return false
      else
        unless ENV['SERVER_ENV'] == 'preprod'
          raise Treasury::Errors::CardIssueError.new(
                  "Card could not be issued for tp_person_id #{owner_id}, CIR: #{
                    cir.id
                  }"
                )
        end
      end
    end

    def all_user_card_data
      @all_user_card_data ||=
        data =
          account
            .vault_client
            .card_api
            .all_for_account(account_id: account.tp_id)
            .to_h
            .dig(:data, :data) || []
      data.select { |d| d['person_id'] == owner_id }
    end

    def sync_cards
      all_user_card_data.map do |card_info|
        create_card(OpenStruct.new(card_info))
      end
      # todo - add ability to match up cards with the card issue record
    end

    def create_card(data)
      existing = Card.find_by(tp_id: data.id)
      return existing if existing

      modality = card_product&.modality || Card::DEFAULT_MODALITY

      card_name =
        if cir.companion.present?
          possessive(cir.companion.first_name)
        else
          existing_card_count =
            if modality == 'physical'
              user.cards.physical.active
            else
              user.cards.virtual.active
            end.not_canceled.count

          "#{modality.capitalize} card #{existing_card_count + 1}"
        end

      card =
        Card.create(
          tp_id: data.id,
          user: user,
          account: account,
          bank_client: account.bank_client,
          fulfillment_status: (data.fulfillment || {})['status'],
          last_four: data.last4,
          pin_is_set: data.pin_is_set || false,
          status: data.status || 'unactivated',
          card_product: card_product,
          modality: modality,
          template: template,
          terminate_after_first_use: template == Card.templates[:single_use],
          expiration: data.expiration,
          name: card_name,
          companion: companion
        )
      if card.persisted?
        card_issue_record.update(card_id: card.id)
        if card.virtual?
          Cards::Updater.new(card: card).update_status(new_status: Card::ACTIVE)
        end
        if card_issue_record.chargeable?
          begin
            charger =
              InternalAdjustments::ChargeCreator.new(
                source: card_issue_record,
                billing_account: card.account,
                ikey: "card-replacement-fee-#{card_issue_record.id}"
              )
            ia = charger.process
            if charger.errors.present?
              ErrorLog.create(
                message: 'Card replacement fee could not be charged',
                source: card_issue_record,
                escalation: ErrorLog::SRE_ESCALATION
              )
            else
              ia.process
            end
          rescue StandardError => e
            ErrorLog.create(
              message: 'Card replacement fee could not be charged',
              source: card_issue_record,
              escalation: ErrorLog::SRE_ESCALATION,
              data: {
                error: e.message
              }
            )
          end
        end

        Canary::Feeder.trigger(
          'cards.limit_sync_checker',
          { id: card.id, async: true, wait_until: 2.hours.from_now }
        )
      end
      HiddenTemple::Card.new(card: card).upsert
      card
    end
  end
end
