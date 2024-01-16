module Traceable
  extend ActiveSupport::Concern

  included do
    # If custom trace_id_field is not defined, use the default
    # trace_id and create a belongs_to association.
    if !respond_to?(:trace)
      belongs_to :trace,
                 optional: true,
                 primary_key: :trace_id,
                 foreign_key: :trace_id
    end

    after_create :touch_trace
    after_save :touch_trace

    def should_touch_trace?
      # default: run on every save. can be customized with traceable_on (below)
      trace_id.present?
    end

    # cause the trace to be updated
    def touch_trace(force: false, force_skip_fees: nil)
      return unless should_touch_trace? || force
      if trace.nil?
        t =
          begin
            Trace.find_or_create_by(trace_id: trace_id)
          rescue ActiveRecord::RecordNotUnique
            Trace.find_by(trace_id: trace_id)
          end
        t.update(force_skip_fees: true) if force_skip_fees
        t.update_from_sources
      else
        trace.update(force_skip_fees: true) if force_skip_fees
        trace.update_from_sources
      end
      reload
    end
  end

  class_methods do
    # allows model to set a custom trace_id field
    def trace_id_field(field)
      define_method :trace_id do
        send(field)
      end

      belongs_to :trace,
                 optional: true,
                 primary_key: :trace_id,
                 foreign_key: field
    end

    # Define which model fields should trigger a trace update
    def traceable_on(*fields)
      define_method :should_touch_trace? do
        return false if trace_id.blank?

        fields.any? { |field| saved_change_to_attribute?(field) }
      end
    end
  end
end
