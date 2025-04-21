module CardEvents
  class Upserter
    include ApplicationHelper

    attr_reader :account, :data

    def initialize(account:, data:)
      @account = account
      @data = OpenStruct.new(data)
    end

    def card_event
      @card_event ||= CardEvent.find_or_initialize_by(external_id: data.id)
    end

    def process
      %w[
        trace_id
        message_type
        network
        processor
        status
        currency
        decline_reason
        network_created_at
      ].map { |k| card_event.send("#{k}=", data.send(k)) }

      card_event.clean_name = merchant_data.name

      %w[created_at updated_at card_id bank_id org_id].map do |k|
        card_event.send("external_#{k}=", data.send(k))
      end

      card_event.amount_in_cents = dollars_to_cents_int(data.amount)
      card_event.merchant = merchant unless card_event.merchant
      card_event.card = card unless card_event.card

      if atm_data
        card_event.atm_network = atm_data['network']
        card_event.atm_network_fee_in_cents =
          (BigDecimal(atm_data['network_fee'] || 0) * 100).to_i
      end

      if pos_data
        card_event.pin_present = pos_data.pin_present
        card_event.pan_entry_mode = pos_data.pan_entry_mode
      end

      if card_event.persisted?
        card_event.save
        RawCardEvent
          .create_or_find_by(card_event_id: card_event.id)
          .tap { |rce| rce.update(raw_response: data.to_h) }
      else
        raw_card_event =
          RawCardEvent
          .new(raw_response: data.to_h)
          .tap do |rce|
            # Need to set `foreign_transaction` on `card_event` before saving
            # in order to assess fees correctly.

            card_event.foreign_transaction = rce.foreign_transaction?
            card_event.save
            rce.update(card_event_id: card_event.id)
          rescue StandardError
            nil
          end
      end

      # card_event.reload.tap do |ce|
      #   if ce.raw_card_event.fraud_risk_score.present?
      #     AccountOwnerships::FraudCalculationJob.perform_later(
      #       user_id: card.user_id,
      #       account_id: account.id
      #     )
      #   end
      # end
      card_event.reload if card_event.persisted?
    rescue ActiveRecord::RecordNotUnique
      CardEvent.find_by(external_id: data.id)
    end

    def card
      @card ||= Card.find_by(tp_id: data.card_id)
    end

    def atm_data
      data.atm
    end

    def merchant_data
      @merchant_data ||= OpenStruct.new(data.merchant)
    end

    def pos_data
      @pos_data ||= OpenStruct.new(data.dig('networkdata', 'pos'))
    end

    def merchant
      return nil unless merchant_data.name

      @merchant ||=
        Merchants::Upserter.new(
          name: merchant_data.name,
          external_id: merchant_data.mid || card_event.external_id,
          mcc: merchant_data.mcc,
          address: merchant_data.address
        ).process
    end
  end
end
