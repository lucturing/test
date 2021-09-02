module Kyc
  class Upserter
    attr_reader :from, :to

    def initialize(from:, to: Time.current)
      @from = from
      @to = to
    end

    def process
      kyc_data.map { |kd| upsert(OpenStruct.new(kd)) }
    end

    def kyc_data
      @kyc_data ||=
        Vault::Client
          .new(context: Vault::Client::TP_FBO_KEY)
          .kyc_api
          .all(from: from, to: to)
    end

    def upsert(data)
      kd = KycDatum.find_by(external_id: data.id)
      params = {
        external_id: data.id,
        alloy: data.alloy,
        alloy_full: data.alloy_full,
        apply_true: data.apply_true,
        external_created_at: data.created_at,
        external_updated_at: data.updated_at,
        middesk: data.middesk,
        middesk_full: data.middesk_full,
        object_id: data.object_id
      }

      if kd
        kd.update(params)
      else
        person_app = PersonApplication.find_by(tp_id: data.object_id)
        kd.create(params.merge(person_application: person_app))
      end
    end
  end
end
