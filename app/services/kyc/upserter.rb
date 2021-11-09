module Kyc
  class Upserter
    attr_reader :from, :to

    def initialize(from:, to: Time.current)
      @from = from
      @to = to
    end

    def process
      kyc_data.map do |kd|
        upsert(OpenStruct.new(kd), person_application_id: kd['object_id'])
      end
    end

    def kyc_data
      @kyc_data ||=
        Vault::Client
          .new(context: Vault::Client::TP_FBO_KEY)
          .kyc_api
          .all(from: from, to: to)
    end

    def deep_redact(value)
      if value.is_a?(Hash)
        value.each do |k, v|
          if v.is_a?(Hash)
            value[k] = deep_redact(v)
          elsif k.match?(/ssn|tin/i)
            value[k] = 'REDACTED'
          else
            value[k] = v
          end
        end
      end
      value
    end

    def upsert(data, person_application_id:)
      kd = KycDatum.find_or_initialize_by(external_id: data.id)
      params = {
        external_id: data.id,
        outcome: data.alloy_full.dig('summary', 'outcome'),
        outcome_reasons: data.alloy_full.dig('summary', 'outcome_reasons'),
        alloy: data.alloy,
        alloy_full: deep_redact(data.alloy_full),
        apply_true: data.apply_true,
        external_created_at: data.created_at,
        external_updated_at: data.updated_at,
        middesk: data.middesk,
        middesk_full: data.middesk_full,
        object_id: person_application_id
      }

      if kd.new_record?
        person_app =
          PersonApplication.find_by(external_id: person_application_id)
        params.merge!(person_application: person_app)
        # trigger a jorb to process this if manual review
      end
      kd.update(params)
    end
  end
end
