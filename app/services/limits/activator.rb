module Limits
  class Activator
    attr_reader :limit_restriction, :errors

    delegate :limited_object,
             :limit_type,
             :period,
             :siblings,
             to: :limit_restriction

    def initialize(limit_restriction:)
      @limit_restriction = limit_restriction
      @errors = []
    end

    def process
      ActiveRecord::Base.transaction do
        unless limit_restriction.save
          limit_restriction
            .errors
            .messages
            .map do |attr, value|
              @errors << { field: attr.to_s, error: value.join(', ') }
            end
          raise ActiveRecord::Rollback, 'Limit Restriction could not be saved'
        end
        deactivate_existing_limit
        activate_new_limit
      end
    end

    private

    def activate_new_limit
      if limit_restriction.activate!
        return true
      else
        msg = 'Limit Restriction could not be activated. Rolling back'
        @errors << { field: 'limited_object_id', error: msg }
        raise ActiveRecord::Rollback, msg
      end
    end

    def existing_limit
      return @existing_limit if @existing_limit
      set = siblings.active
      if set.count <= 1
        @existing_limit = set.first
      else
        ErrorLog.create(
          location: "#{self.class}#existing_limit",
          source: limited_object,
          message: 'Limited Object has too many active limit restrictions',
          data: {
            limited_object_type: limited_object.class,
            limited_object_id: limited_object.id,
            period: period,
            limit_type: limit_type
          },
          escalation: ErrorLog::SRE_ESCALATION
        )
        @existing_limit = set.order(:activated_at).last
      end
    end

    def deactivate_existing_limit
      return unless existing_limit
      unless existing_limit.deactivate!
        msg = "Could not deactivate existing limit ##{existing_limit.id}"
        @errors << { field: "existing-#{existing_limit.id}", error: msg }
        raise ActiveRecord::Rollback, msg
      end
    end
  end
end
