module Limits
  class Activator
    attr_reader :params, :limit_restriction, :limited_object, :errors

    def initialize(params:, limit_restriction:)
      @params = OpenStruct.new(params)
      @limit_restriction = limit_restriction
      @limited_object = limit_restriction.limited_object
      @errors = []
    end

    def process
      if limit_restriction.save
        ActiveRecord::Base.transaction do
          active_existing_limits_for_object.map do |lr|
            deactivate_existing_limits(lr)
          end
        end

        if errors.present?
          limit_restriction.destroy
          return nil
        end

        if limit_restriction.activate!
          return true
        else
          reactivate_previous_limit
        end
      else
        limit_restriction
          .errors
          .messages
          .map do |attr, value|
            @errors << { field: attr.to_s, error: value.join(', ') }
          end
      end
    end

    def active_existing_limits_for_object
      @active_existing_limits_for_object ||=
        LimitRestriction.where(
          limited_object: limited_object,
          limit_type: params.limit_type,
          period: params.period
        ).active
    end

    def deactivate_existing_limits(limit_restriction)
      unless limit_restriction.deactivate!
        errors << {
          field: "existing-#{lr.id}",
          error: 'Could not deactivate existing limit'
        }
      end
    end

    def reactivate_previous_limit
      last_lr =
        LimitRestriction
          .where(limit_type: params.limit_type)
          .where.not(id: limit_restriction.id)
          .order(activated_at: :desc)
          .last

      if last_lr&.reactivate!
        limit_restriction.destroy
        errors << {
          field: 'limited_object_id',
          error:
            'limit creation failed and rollback to last limit was successful'
        }
      else
        ErrorLog.create(
          location: 'Limits::Creator',
          message:
            'limit restriction activate failed and last limit could not be reactivated',
          source: last_lr || limit_restriction,
          data: params.to_h
        )
        errors << {
          field: 'limited_object_id',
          error:
            'limit creation failed and rollback could not occur, admin has been notified'
        }
      end
    end
  end
end
