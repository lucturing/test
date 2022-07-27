module Kyc
  class Upserter
    attr_reader :data

    def initialize(data:)
      @data = OpenStruct.new(data)
    end

    def person_app
      @person_app ||=
        PersonApplication.find_by(external_id: person_application_id)
    end

    def person_application_id
      data['object_id']
    end

    def raw_outcome
      @raw_outcome ||=
        data.alloy_full.dig('summary', 'outcome').presence ||
          data.alloy_full.dig('data', 'outcome').presence
    end

    def outcome_reasons
      outcome_reasons ||= data.alloy_full.dig('summary', 'outcome_reasons')
    end

    def outcome
      @outcome ||=
        raw_outcome == 'Waiting for Docs' ? 'Manual Review' : raw_outcome
    end

    def kd
      @kd ||= KycDatum.find_or_initialize_by(external_id: data.id)
    end

    def process
      to_save = params

      if kd.new_record?
        to_save.merge!(person_application: person_app)
      else
        # preserve initial payload response because the subsequent ones are garbage
        to_save.merge(
          outcome: kd.outcome.presence || outcome,
          outcome_reasons: kd.outcome_reasons.presence || outcome_reasons,
          alloy_full: kd.alloy_full || deep_redact(data.alloy_full)
        )
      end

      Kyc::ProcessorJob.perform_later(id: kd.id) if kd.update(params)
    rescue ActiveRecord::RecordNotUnique, PG::UniqueViolation
      true
    end

    def params
      @params ||=
        {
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
  end
end
