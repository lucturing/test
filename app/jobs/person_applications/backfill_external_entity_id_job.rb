module PersonApplications
  class BackfillExternalEntityIdJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil)
      if id
        pa = PersonApplication.find_by(id:)
        client = Vault::Client.new
        response = client.alloy_entity_api.update(
          id: pa.alloy_entity_token,
          data: { external_entity_id: pa.external_id }
        )
      else
        PersonApplication.where.not(external_id: nil,
                                    kyc_entity_token: nil).each do |pa|
          BackfillExternalEntityIdJob.perform_later(id: pa.id)
        end
      end
    end
  end
end
