module Kyc
  class Upserter
    attr_reader :from

    def initialize(from:)
      @from = from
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
          .all(from: from)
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
      raw_outcome =
        data.alloy_full.dig('summary', 'outcome').presence ||
          data.alloy_full.dig('data', 'outcome').presence
      outcome =
        raw_outcome == 'Waiting for Docs' ? 'Manual Review' : raw_outcome
      outcome_reasons = data.alloy_full.dig('summary', 'outcome_reasons')

      params = {
        external_id: data.id,
        outcome: outcome,
        outcome_reasons: outcome_reasons,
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
      else
        # preserve initial payload response because the subsequent ones are garbage
        params.merge(
          outcome: kd.outcome.presence || outcome,
          outcome_reasons: kd.outcome_reasons.presence || outcome_reasons,
          alloy_full: kd.alloy_full || deep_redact(data.alloy_full)
        )
      end

      Kyc::ProcessorJob.perform_later(id: kd.id) if kd.update(params)
    end
  end
end
