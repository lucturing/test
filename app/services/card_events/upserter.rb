module CardEvents
  class Upserter
    include ApplicationHelper

    attr_reader :account, :data

    def initialize(account:, data:)
      @account = account
      @data = OpenStruct.new(data)
    end

    def card_event
      @card_event ||= CardEvent.find_or_initialize_by(external_id: data['id'])
    end

    def process
      %w[trace_id message_type network processor status currency].map do |k|
        card_event.send("#{k}=", data.send(k))
      end

      %w[created_at updated_at card_id bank_id org_id].map do |k|
        card_event.send("external_#{k}=", data.send(k))
      end

      card_event.amount_in_cents = dollars_to_cents_int(data.amount_in_cents)
      card_event.merchant = merchant unless card_event.card
      card_event.card = card unless card_event.card

      card_event.save

      card_event
    end

    def card
      @card ||= Card.find_by(tp_id: data.card_id)
    end

    def merchant
      return @merchant if @merchant
      mdata = OpenStruct.new(data.merchant)

      @merchant =
        Merchant.find_or_initialize_by(external_id: mdata.mid, mcc: mdata.mcc)

      @merchant.name = mdata.name
      addr = mdata.address || {}
      @merchant.city = addr['city']
      @merchant.state = addr['state']
      @merchant.postal_code = addr['postal_code']
      @merchant.country = addr['country']

      @merchant.save
      @merchant
    end
  end
end
