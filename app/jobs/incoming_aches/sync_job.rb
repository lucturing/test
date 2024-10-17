module IncomingAches
  class SyncJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil, account_id: nil, from: nil, to: nil)
      if id.present?
        incoming = ::IncomingAchDatum.find_by(id:)
        return if incoming.blank?

        enrichment = Transactions::Bureau.new.enrich(
          data: [
            ::IncomingAchDatum.to_enrichment_data(incoming)
          ]
        )
        incoming.update_from_upstream(
          enrichment:
        )
      else
        IncomingAches::Sync.new(
          from: from ? Date.parse(from) : nil,
          to: to ? Date.parse(to) : nil,
          account_id:
        ).process
      end
    end
  end
end
