module PersonApplications
  class BackfillExternalEntityIdJob < ActiveJob::Base
    queue_as :ultralow

    def perform(id: nil)
      if id
        pa = PersonApplication.find_by(id:)
        client = Vault::Client.new
        response = client.alloy_entity_api.update(
          id: pa.kyc_entity_token,
          data: { external_entity_id: pa.external_id }
        )
        if response.data.status_code == 429
          BackfillExternalEntityIdJob.set(wait_until: rand(1..120).seconds.from_now).perform_later(id: pa.id)
          return
        elsif response.data.status_code == 200
          return true
        end

        ErrorLog.create(
          data: response.data,
          location: 'BackfillExternalEntityIdJob',
          message: 'Alloy entity update request failed',
          source: pa
        )
      else
        wait_until = Time.current
        PersonApplication.where.not(external_id: nil).where.not(
          kyc_entity_token: nil
        ).each_with_index do |pa, idx|
          wait_until += 90.seconds if (idx % 500 == 0) && (idx != 0)
          BackfillExternalEntityIdJob.set(wait_until:).perform_later(id: pa.id)
        end
      end
    end
  end
end
