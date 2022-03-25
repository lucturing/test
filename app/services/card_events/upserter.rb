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

      card_event.save
      card_event
    rescue ActiveRecord::RecordNotUnique
      CardEvent.find_by(external_id: data.id)
    end

    def card
      @card ||= Card.find_by(tp_id: data.card_id)
    end

    def atm_data
      data.atm
    end

    def merchant
      mdata = OpenStruct.new(data.merchant)
      return nil unless mdata['name']
      @merchant ||=
        Merchants::Upserter.new(
          name: mdata['name'],
          external_id: mdata['mid'],
          mcc: mdata['mcc'],
          address: mdata['address']
        ).process
    end
  end
end
